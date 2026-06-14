class FontFamily {
  PFont[] normal; // fontes normais
  PFont[] italic; // fontes em itálico

  FontFamily(String[] normalNames, String[] italicNames) {
    // carrega as fontes
    normal = loadFonts(normalNames);
    italic = loadFonts(italicNames);

    // se não existir itálico usa versão normal
    if (italic.length == 0) {
      italic = normal;
    }
  }

  PFont[] loadFonts(String[] names) {
    ArrayList<PFont> list = new ArrayList<PFont>();

    for (String n : names) {
      PFont f = createFont(n, 120);
      if (f != null) {
        list.add(f);
      }
    }
    if (list.size() == 0) {
      list.add(createFont("Arial", 120));
    }
    return list.toArray(new PFont[list.size()]);
  }


  // devolve uma fonte em específico
  PFont get(int i, boolean isItalic) {
    PFont[] arr;

    if (isItalic) {
      arr = italic;
    } else {
      arr = normal;
    }

    if (arr == null || arr.length == 0) { // em caso de não haver 
      return createFont("Arial", 120);
    }
    int idx = constrain(i, 0, arr.length - 1);

    if (arr[idx] != null) {
      return arr[idx];
    }

    for (int j = 0; j < arr.length; j++) {
      if (arr[j] != null) {
        return arr[j];
      }
    }

    return createFont("Arial", 120);
  }



  int count(boolean isItalic) {
    PFont[] arr;

    if (isItalic) {
      arr = italic;
    } else {
      arr = normal;
    }

    if (arr == null) {
      return 1;
    }

    int c = 0;
    for (int i = 0; i < arr.length; i++) {
      if (arr[i] != null) c++;
    }
    return max(1, c);
  }
}
