// LETTER ENGINE ---------------------------------
// by Bruna Branco & Maria Miguel
// TI, MDM, FCTUC
// 2025/2026
// -----------------------------------------------


import processing.sound.*;
import processing.serial.*;
import processing.video.*;
import gab.opencv.*;

Serial myPort;

String[] words = {
  "CHAOS", "VELOCITY", "MACHINE", "NOISE", "LIBERTY",
  "DYNAMISM", "EXPLOSIONS", "MOVEMENT", "RHYTHM",
  "POWER", "IMPACT", "VIBRATION", "WAR", "FUTURE", "INDUSTRY"
};

int current_word = 0; // Palavra atual da lista
int current_letter = 0; // Letra selecionada (vermelha)

// Estado atual da palavra
String word;
int nc; // Número de caracteres da palavra atual

// Estado de cada letra da palavra
int[] letter_family; // Família da fonte para cada letra (0=Georgia, 1=Poppins)
int[] letter_weight; // Peso da fonte para cada letra (0=light, 3=semibold)
float[] letter_size; // Tamanho de cada letra

boolean[] letter_italic; // Italic ativado para cada letra (false=normal, true=italic)
float[] letter_rotation; // Rotacao de cada letra

float[] letter_x; // posicao x de cada letra
float[] letter_y; // posicao y de cada letra
float[] letter_vx; // vel x de cada letra
float[] letter_vy; // vel y de cada letra

float[] letter_alpha; // opacidade de cada letra
color[] letter_color; // cor de cada letra

float sensorValue_thick = 0; // valor do potenciometro thickness -> thin-bold
float sensorValue_size = 0; // valor do potenciometro size
float lastSensorValue_size = -1;
boolean weightUpdated = false;
boolean sizeUpdated = false;

FontFamily[] families;

// SOM
AudioIn mic;
Amplitude analyzer;
boolean mic_active = false; // estado do switch
float sound_level = 0; // nivel do som
FFT fft;
int bandas = 8;
float[] espectro = new float[bandas];

// verifica se o Arduino já está pronto para receber dados por causa da primeira letra
boolean arduinoReady = false;

// DARK/LIGHT MODE
color bg = color(255);
color text = color(0);

// TIMER -> terminar poster
int lastInteraction = 0;
int idleTime = 60 * 1000; // 1 minuto
boolean resetting = false;

void setup() {
  size(450, 636);
  pixelDensity(1);

  // println(Serial.list());
  String portName = Serial.list()[2];
  myPort = new Serial(this, portName, 9600);
  myPort.bufferUntil('\n');
  myPort.clear();

  // todas as fontes usadas
  families = new FontFamily[] {
    new FontFamily(
    //cria fonte EBGaramond
    new String[] {"EBGaramond Regular.ttf", "EBGaramond Medium.ttf", "EBGaramond Bold.ttf" },
    new String[] {"EBGaramond Italic.ttf", "EBGaramond Medium Italic.ttf", "EBGaramond Bold Italic.ttf"}),
    //cria fonte Futura
    new FontFamily(
    new String[] {"Futura Light.ttf", "Futura.ttf", "Futura Medium.ttf", "Futura Bold.ttf"},
    new String[] {"Futura Light Italic.ttf", "Futura Italic.ttf", "Futura Medium Italic.ttf", "Futura Bold Italic.ttf"}),
    //cria fonte Block BE
    new FontFamily(
    new String[] {"BlockBE Regular.ttf", "BlockBE Condensed.ttf"},
    new String[] {"BlockBE Italic.ttf", "BlockBE Condensed Italic.ttf"})
  };


  // escolhe aletoriamente uma palavra dentro do array
  current_word = int(random(words.length));
  word = words[current_word];
  randomWord(word);


  // envia a primeira letra para o LCD
  String current = word.substring(current_letter, current_letter + 1);
  current = normalizeLetter(current);

  // SOM
  mic = new AudioIn(this, 0);
  analyzer = new Amplitude(this);
  analyzer.input(mic);
  fft = new FFT(this, bandas);
  fft.input(mic);
  mic.start();
}


void draw() {
  background(bg);

  fill(text);

  textFont(families[1].get(1, false));
  textSize(15);
  String maria = "Maria Miguel";
  float x_maria = width - 30 - textWidth(maria);
  String title = "Letter Engine";
  float x_title = width/2 - textWidth(title)/2;
  String year = "2026";
  float x_year = width - 30 - textWidth(year);

  text("Bruna Branco", 30, height-30);
  text(maria, x_maria, height-30);
  text("MDM", 30, 40);
  text(title, x_title, 40);
  text(year, x_year, 40);

  word = words[current_word];
  nc = word.length();

  float y = height/2;

  float total_width = 0;
  for (int j = 0; j < nc; j++) {
    textFont(families[letter_family[j]].get(letter_weight[j], letter_italic[j]));
    textSize(letter_size[j]);
    total_width += textWidth(word.substring(j, j+1));
  }


  float x = width/2 - total_width/2;

  // atualiza a posicao da letra
  updateLetterWithSound();

  for (int j = 0; j < nc; j++) {
    String letter = word.substring(j, j+1);

    textFont(families[letter_family[j]].get(letter_weight[j], letter_italic[j]));
    textSize(letter_size[j]);
    //fill(red(text), green(text), blue(text), letter_alpha[j]);
    fill(letter_color[j]);

    pushMatrix();
    translate(x + textWidth(letter)/2 + letter_x[j], y + letter_y[j]);
    rotate(letter_rotation[j]);
    text(letter, -textWidth(letter)/2, 0);
    popMatrix();

    x += textWidth(letter);
  }

  // atualiza potenciometro thickness
  updateWeight();

  // atualiza potenciometro size
  updateSize();
  
  
  int timeSinceInteraction = millis() - lastInteraction;
  int timeLeft = idleTime - timeSinceInteraction;
  
  if (timeLeft > 0 && timeLeft < 10000) {
    drawCountdown(timeLeft);
  }
  
  // verifica se ja terminou => parado mais de 1min
  checkIdle();
}



// LIGAÇÃO ARDUINO ----------------------------------------
void serialEvent(Serial port) {
  try {
    String inString = port.readStringUntil('\n');
    if (inString == null) return;

    inString = trim(inString);

    // POTENCIOMETROS
    if (inString.startsWith("p_thick:")) { // potenciometro -> muda peso (thin-bold)
      registerInteraction();
      sensorValue_thick = float(trim(inString.substring(8)));
      weightUpdated = true;
    } else if (inString.startsWith("p_size:")) { // potenciometro -> muda tamanho
      registerInteraction();
      sensorValue_size = float(trim(inString.substring(7)));
      sizeUpdated = true;

      // BOTOES
    } else if (inString.equals("S")) { // botão -> save poster
      registerInteraction();
      saveFrame("letter_engine_######.png");
    } else if (inString.equals("F")) { // botão -> muda fonte
      registerInteraction();
      letter_family[current_letter] = (letter_family[current_letter] + 1) % families.length;
      letter_italic[current_letter] = false;
    } else if (inString.equals("L")) { // botão -> muda letra
      registerInteraction();
      current_letter = (current_letter + 1) % nc;
      String current = word.substring(current_letter, current_letter + 1);
      // envia para o arduino a letra atual
      current = normalizeLetter(current);
      myPort.write(current + "\n");
    } else if (inString.equals("W")) { // botão -> muda itálico
      registerInteraction();
      letter_italic[current_letter] = !letter_italic[current_letter];

      // ROTARY ENCODER
    } else if (inString.equals("D")) { // encoder -> rodar letra para a dta
      registerInteraction();
      letter_rotation[current_letter] += radians(10);
    } else if (inString.equals("E")) { // encoder -> rodar letra para a esq
      registerInteraction();
      letter_rotation[current_letter] -= radians(10);

      // SWITCH
    } else if (inString.equals("ON")) {
      registerInteraction();
      mic_active = true;
    } else if (inString.equals("OFF")) {
      registerInteraction();
      mic_active = false;
      sound_level = 0;
      letter_vx[current_letter] = 0;
      letter_vy[current_letter] = 0;

      // LCD
    } else if (inString.equals("READY")) {
      registerInteraction();
      arduinoReady = true;
      String current = word.substring(current_letter, current_letter + 1);
      current = normalizeLetter(current);
      myPort.write(current + "\n");

      // SENSOR DE LUZ
    } else if (inString.equals("DARK")) {
      bg = color(0);
      text = color(255);
    } else if (inString.equals("LIGHT")) {
      bg = color(255);
      text = color(0);
    }
  }
  catch (Exception e) {
    e.printStackTrace();
  }
}
