
class TuitionFee {
  final String programCode;
  final String programName;
  final String academicYear;
  final int amount;
  final String currency;

  const TuitionFee({
    required this.programCode,
    required this.programName,
    required this.academicYear,
    required this.amount,
    this.currency = 'KZT',
  });
}
