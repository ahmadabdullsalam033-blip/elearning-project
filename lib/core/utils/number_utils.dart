String toArabicNumerals(dynamic number) {
  const western = ['0','1','2','3','4','5','6','7','8','9'];
  const arabic  = ['٠','١','٢','٣','٤','٥','٦','٧','٨','٩'];
  var s = number.toString();
  for (var i = 0; i < western.length; i++) {
    s = s.replaceAll(western[i], arabic[i]);
  }
  return s;
}
