// PALAVRA ----------------------------------------------
void randomWord(String w) {
  nc = w.length();
  letter_family = new int[nc];
  letter_weight = new int[nc];
  letter_size = new float[nc];
  letter_italic = new boolean[nc];
  letter_rotation = new float[nc];
  letter_x = new float[nc];
  letter_y = new float[nc];
  letter_vx = new float[nc];
  letter_vy = new float[nc];
  letter_alpha = new float[nc];
  letter_color = new color[nc];

  for (int j = 0; j < nc; j++) {
    letter_family[j] = 0;
    letter_weight[j] = 0;
    letter_size[j] = 60; // tamanho default de cada letra
    letter_italic[j] = false;
    letter_rotation[j] = 0;
    letter_x[j] = 0;
    letter_y[j] = 0;
    letter_vx[j] = 0;
    letter_vy[j] = 0;
    letter_alpha[j] = 255;
    letter_alpha[j] = text;
  }

  current_letter = 0;
}


// ATUALIZAR VALOR POTENC THICKNESS ---------------------------------------
void updateWeight() {

  if (!weightUpdated) {
    return;
  }

  int fam = letter_family[current_letter];

  int maxWeights =  families[fam].count(false) - 1;

  if (maxWeights < 0) maxWeights = 0;
  int mappedPot = int(map(sensorValue_thick, 1, 1023, 0, maxWeights));

  mappedPot = constrain(mappedPot, 0, maxWeights);
  letter_weight[current_letter] = mappedPot;

  weightUpdated = false;
}


// ATUALIZAR VALOR POTENC SIZE ---------------------------------------
void updateSize() {
  if (!sizeUpdated) return;

  // primeira leitura -> guarda apenas o valor não o usa para alterar o tamanho da letra
  // evita "saltos" de tamanhos
  if (lastSensorValue_size == -1) {
    lastSensorValue_size = sensorValue_size;
    sizeUpdated = false;
    return;
  }

  // diferença do movimento do potenciometro
  float delta = sensorValue_size - lastSensorValue_size;

  // controla o quanto o tamanho muda quando o potenciómetro roda
  float sensitivity = 0.2;

  // pega no tamanho atual da letra e vai alterando aos poucos
  letter_size[current_letter] += delta * sensitivity;

  // limites
  letter_size[current_letter] = constrain(letter_size[current_letter], 40, 350);

  // guardar o último valor
  lastSensorValue_size = sensorValue_size;

  sizeUpdated = false;
}



// MOVIMENTO DA LETRA --------------------------------
void updateLetterWithSound() {
  if (!mic_active) return;
  if (resetting) return;
  registerInteraction();

  // analisar o som
  sound_level = analyzer.analyze();
  fft.analyze(espectro);
  println(sound_level);

  // VELOCIDADE DAS LETRAS
  float speed = map(sound_level, 0, 1, 0.3, 15); // pouco som -> lento VS mto som -> rapido

  // adicionar direcao aleatoria
  letter_vx[current_letter] += random(-speed, speed);
  letter_vy[current_letter] += random(-speed, speed);

  // limitar a vel max
  letter_vx[current_letter] = constrain(letter_vx[current_letter], -speed*2, speed*2);
  letter_vy[current_letter] = constrain(letter_vy[current_letter], -speed*2, speed*2);

  // atrito
  letter_vx[current_letter] *= 0.95;
  letter_vy[current_letter] *= 0.95;

  // atualizar posicao
  letter_x[current_letter] += letter_vx[current_letter];
  letter_y[current_letter] += letter_vy[current_letter];

  float bass = espectro[0] + espectro[1];
  letter_alpha[current_letter] = constrain(map(bass, 0, 0.5, 50, 255), 50, 255);
  float amount = constrain(map(bass, 0, 0.05, 0, 1), 0, 1);
  color baseColor = text;
  color targetColor = color(#EA1313);
  letter_color[current_letter] = lerpColor(baseColor, targetColor, amount);
  
  // BASE LAYOUT
  float total_width = 0;
  for (int j = 0; j < nc; j++) {
    textFont(families[letter_family[j]].get(letter_weight[j], letter_italic[j]));
    textSize(letter_size[j]);
    total_width += textWidth(word.substring(j, j+1));
  }

  float base_x = width/2 - total_width/2;
  for (int j = 0; j < current_letter; j++) {
    textFont(families[letter_family[j]].get(letter_weight[j], letter_italic[j]));
    textSize(letter_size[j]);
    base_x += textWidth(word.substring(j, j+1));
  }
  float base_y = height/2;
  
  // METRICAS REAIS DA LETRA ATUAL
  textFont(families[letter_family[current_letter]].get(letter_weight[current_letter], letter_italic[current_letter]));
  textSize(letter_size[current_letter]);
  
  float letter_w = textWidth(word.substring(current_letter,current_letter + 1));
  float letter_h = textAscent() + textDescent();

  // LIMITES DA JANELA
  float margin = 80; // margem extra das bordas da janela
  
  float minX = -base_x + margin + letter_w/2;
  float maxX = width - base_x - letter_w/2 - margin;
  
  float minY = -base_y + margin;
  float maxY = height - base_y - letter_h - margin;

  // BOUNCE 
  if (letter_x[current_letter] < minX) {
    letter_x[current_letter] = minX;
    letter_vx[current_letter] *= -0.6;
  }
  if (letter_x[current_letter] > maxX) {
    letter_x[current_letter] = maxX;
    letter_vx[current_letter] *= -0.6;
  }
  if (letter_y[current_letter] < minY) {
    letter_y[current_letter] = minY;
    letter_vy[current_letter] *= -0.6;
  }
  if (letter_y[current_letter] > maxY) {
    letter_y[current_letter] = maxY;
    letter_vy[current_letter] *= -0.6;
  }
}

// DETETAR ULTIMA INTERACAO
void registerInteraction() {
  lastInteraction = millis();
}

// VERIFICAR SE ESTÁ PARADO
void checkIdle() {
  if(resetting) return;
  
  if(millis() - lastInteraction > idleTime) {
    finishPoster();
  }
}

// DESENHAR CONTAGEM DECRESCENTE
void drawCountdown(int timeLeft) {
  float seconds = ceil(timeLeft / 1000.0);
  
  fill(#C41818);
  textFont(families[1].get(1, false));
  textSize(15);
  
  String message = "Reset in " + int(seconds);
  float x_message = width/2 - textWidth(message)/2;
  text(message, x_message, height-30);
}

// TERMINAR POSTER
void finishPoster() {
  resetting = true;
  
  saveFrame("letter_engine_######.png");
  newPoster();
  
  resetting = false;
}

// CRIAR NOVO POSTER
void newPoster() {
  current_word = int(random(words.length));
  word = words[current_word];
  
  randomWord(word);
  
  current_letter = 0;
  
  for(int i = 0; i < nc; i++) {
    letter_x[i] = 0;
    letter_y[i] = 0;
    letter_vx[i] = 0;
    letter_vy[i] = 0;
    letter_size[i] = 60;
    letter_family[i] = 0;
    letter_weight[i] = 0;
    letter_italic[i] = false;
    letter_rotation[i] = 0;
    letter_alpha[i] = 255;
  }
  
  lastInteraction = millis();
  registerInteraction();
}

// RETIRA OS ACENTOS ÀS LETRAS --------------------------------
// é importante se não as letras com acentos não aparecem no LCD
String normalizeLetter(String s) {

  s = s.replace("Á", "A");
  s = s.replace("À", "A");
  s = s.replace("Â", "A");
  s = s.replace("Ã", "A");

  s = s.replace("É", "E");
  s = s.replace("Ê", "E");

  s = s.replace("Í", "I");

  s = s.replace("Ó", "O");
  s = s.replace("Ô", "O");
  s = s.replace("Õ", "O");

  s = s.replace("Ú", "U");

  s = s.replace("Ç", "C");

  return s;
}
