// LETTER ENGINE ----------------------------------------------------------------
// By Bruna Branco & Maria Miguel
// TI, MDM, FCTUC
// 2025/2026
// ------------------------------------------------------------------------------



// ---------------- LCD ----------------
//bibliotecas
#include <U8g2lib.h>  // biblioteca gráfica
#include <Wire.h>     // envia e recebe dados
// cria um objeto da biblioteca
U8G2_SH1106_128X64_NONAME_1_HW_I2C lcd(U8G2_R0, U8X8_PIN_NONE);
String currentLetter = "";  // letra manipulada


// ---------------- BOTÕES ----------------
int buttonS = 4;  // save
int buttonL = 5;  // altera letra
int buttonF = 6;  // altera fonte
int buttonW = 7;  // altera italico

// estados debounce botões
bool lastS = HIGH, lastF = HIGH, lastL = LOW, lastW = HIGH;

unsigned long lastDebounceS = 0;  // save
unsigned long lastDebounceF = 0;  // fonte
unsigned long lastDebounceL = 0;  // letra
unsigned long lastDebounceW = 0;  // peso

long debounceDelay = 50;


// ---------------- POTENCIOMETROS ----------------
// thin-bold -> thickness
int potenc_thick = A1;
int tolerance_thick = 20;
unsigned long debouncePotenc_thick = 50;
int stable_thick = 0;
int savedValue_thick = 0;
bool checking_thick = false;
unsigned long lastDebounceTime_thick = 0;

// size
int potenc_size = A0;
int tolerance_size = 20;
unsigned long debouncePotenc_size = 50;
int stable_size = 0;
int savedValue_size = 0;
bool checking_size = false;
unsigned long lastDebounceTime_size = 0;


// ---------------- ROTARY ENCODER ----------------
int encoderPinA = 2;  // CLK pin
int encoderPinB = 9;  // DT pin
int encoderBtn = 10;  // SW pin
volatile int count = 0;
volatile bool encoderMov = false;
volatile char encoderDirection = ' ';


// ---------------- SWITCH ----------------
const int switchPin = 11;
bool switch_prev = HIGH;
bool switch_state = HIGH;
bool switchLogicalState = false;
unsigned long lastDebounceSwitch = 0;

// ---------------- LDR ----------------
int sensorPin = A2;
int sensorValue = 0;
int lightThreshold = 800;
int darkThreshold = 850;
bool lastSensorState = false;


void setup() {
  Serial.begin(9600);

  // BOTOES
  pinMode(buttonS, INPUT);  // download
  pinMode(buttonL, INPUT);  // letra
  pinMode(buttonF, INPUT);  // fonte
  pinMode(buttonW, INPUT);  // peso

  // POTENCIOMETROS
  stable_thick = analogRead(potenc_thick);  // thin-bold -> thickness
  stable_size = analogRead(potenc_size);    // size

  // ROTARY ENCODER
  pinMode(encoderPinA, INPUT_PULLUP);
  pinMode(encoderPinB, INPUT_PULLUP);
  pinMode(encoderBtn, INPUT_PULLUP);
  attachInterrupt(digitalPinToInterrupt(encoderPinA), encoderRead, CHANGE);

  // SWITCH
  pinMode(switchPin, INPUT_PULLUP);
  switch_state = digitalRead(switchPin);
  switch_prev = switch_state;
  switchLogicalState = false;

  // PAINEL LCD
  lcd.begin();
  Serial.println("READY");

  // LDR
  sensorValue = analogRead(sensorPin);
  if (sensorValue < lightThreshold) {
    lastSensorState = true;
    Serial.println("LIGHT");
  } else {
    lastSensorState = false;
    Serial.println("DARK");
  }
}


void loop() {
  unsigned long now = millis();

  // ---------------- PAINEL LCD ----------------
  // recebe letra do processing
  if (Serial.available()) {
    currentLetter = Serial.readStringUntil('\n');

    // desenha LCD
    lcd.firstPage();
    do {
      lcd.setFont(u8g2_font_inr38_mf);
      lcd.drawStr(50, 50, currentLetter.c_str());
    } while (lcd.nextPage());
  }


  // ---------------- BOTÕES ----------------
  // download
  if (readTouchButton(buttonS, lastS)) {
    Serial.println("S");
  }
  // letra
  if (readTouchButton(buttonL, lastL)) {
    Serial.println("L");
  }
  // fonte
  if (readTouchButton(buttonF, lastF)) {
    Serial.println("F");
  }
  // peso
  if (readTouchButton(buttonW, lastW)) {
    Serial.println("W");
  }

  // ---------------- POTENCIÓMETRO ----------------
  // thickness
  readPoten(potenc_thick, stable_thick, savedValue_thick, checking_thick, lastDebounceTime_thick, tolerance_thick, debouncePotenc_thick, now, "p_thick:");

  // size
  readPoten(potenc_size, stable_size, savedValue_size, checking_size, lastDebounceTime_size, tolerance_size, debouncePotenc_size, now, "p_size:");


  // ---------------- ENCODER ----------------
  if(encoderMov) {
    Serial.println(encoderDirection);
    encoderMov = false;
  }


  // ---------------- SWITCH ----------------
  bool switch_read = digitalRead(switchPin);

  if (switch_read != switch_prev) {
    lastDebounceSwitch = now;
    switch_prev = switch_read;
  }

  if ((now - lastDebounceSwitch) > debounceDelay) {
    if (switch_read != switch_state) {
      switch_state = switch_read;

      switchLogicalState = !switchLogicalState;

      if (switchLogicalState) {
        Serial.println("ON");
      } else {
        Serial.println("OFF");
      }
    }
  }

  // ---------------- LDR ----------------
  sensorValue = analogRead(sensorPin);

  if (!lastSensorState && sensorValue < lightThreshold) {  // light
    lastSensorState = true;
    Serial.println("LIGHT");
  }

  else if (lastSensorState && sensorValue > darkThreshold) {  // dark
    lastSensorState = false;
    Serial.println("DARK");
  }
}

// faz a leitura e o debounced do rotary encoder ----------------------------------------------------
void encoderRead() {
  int sinalA = digitalRead(encoderPinA);
  int sinalB = digitalRead(encoderPinB);

  if(sinalA != sinalB) {
    count++;
    encoderDirection = 'D';
  } else {
    count--;
    encoderDirection = 'E';
  }

  encoderMov = true;
}

// faz a leitura e o debounced dos botoes touch ----------------------------------------------------
bool readTouchButton(int pin, bool &lastState) {
  bool reading = digitalRead(pin);

  if (reading == HIGH && lastState == LOW) {
    lastState = reading;
    return true;
  }

  lastState = reading;
  return false;
}


// faz a leitura e o debounced dos potenciómetros ----------------------------------------------------
bool readPoten(int pin, int &stableValue, int &savedValue, bool &checking, unsigned long &lastTime,
               int tolerance, unsigned long debounceTime, unsigned long now, String label) {

  int reading = analogRead(pin);

  if (abs(reading - stableValue) > tolerance) {
    if (!checking) {
      lastTime = now;
      checking = true;
    }
    savedValue = reading;
  }

  if (checking && (now - lastTime > debounceTime)) {
    if (abs(savedValue - stableValue) > tolerance) {
      stableValue = savedValue;
      Serial.println(label + String(savedValue));
      checking = false;
      return true;
    }
    checking = false;
  }

  return false;
}
