import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// Outer height of every card on the applicant Home and Applications pages
/// at the default text scale.
///
/// Rounded midpoint of the previous sizes at a phone width: home cards were
/// 86 and application cards were 59.6.
const double kApplicantCardHeight = 73;

/// Height inside the glass card's 1px border at the default text scale.
const double kApplicantCardBodyHeight = kApplicantCardHeight - 2;

/// Body height that stays [kApplicantCardBodyHeight] at normal text and grows
/// with the text scale so the title, subtitle and progress slot still fit.
double applicantCardBodyHeight(BuildContext context) {
  final scale = MediaQuery.textScalerOf(context).scale(1);
  const textBlock = 14 * 1.25 + 2 + 12 * 1.3 + 4 + 2;
  return math.max(kApplicantCardBodyHeight, textBlock * scale);
}
