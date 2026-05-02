// Intake matching utilities.
//
// APU intake codes can include a specialisation suffix:
//   - Base intake:           `UCDF2408ICT`
//   - Specialisation intake: `UCDF2408ICT(SE)`, `UCDF2408ICT(DI)`, etc.
//
// These are treated as **distinct** intakes. A student in `UCDF2408ICT(SE)`
// only sees entries whose intake field is exactly `UCDF2408ICT(SE)`. The base
// `UCDF2408ICT` is its own intake (the unspecialised cohort) and its classes
// must not leak into specialisation views.

/// Extract the base intake code (without specialisation suffix).
/// e.g. `UCDF2408ICT(SE)` → `UCDF2408ICT`
String baseIntake(String intake) {
  final idx = intake.indexOf('(');
  return idx > 0 ? intake.substring(0, idx) : intake;
}

/// Returns true if [entryIntake] is relevant for a user who selected
/// [userIntake]. Match is strict / exact.
bool intakeMatches(String entryIntake, String userIntake) {
  return entryIntake == userIntake;
}
