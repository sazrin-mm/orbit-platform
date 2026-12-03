/// Canonical Budget & Cost Centre Models for ORBIT.
///
/// Derived authoritatively from budget_costcentre_coordinator_by_faculty.xlsx.
class BudgetAccount {
  const BudgetAccount({
    required this.budgetAccountId,
    required this.facultyId,
    required this.costCentreCode,
    required this.budgetCode,
    required this.accountName,
    this.operatingYear,
    this.isActive = true,
  });

  /// Identifier (e.g. 'ACC-FBM-611004')
  final String budgetAccountId;

  /// Owning Faculty ID (e.g. 'FAC-FBM')
  final String facultyId;

  /// Operating Cost Centre as a STRING identifier (e.g. '5410', '5420', '5430', '5440', '5450')
  final String costCentreCode;

  /// Budget Line as a STRING identifier (e.g. '611004')
  final String budgetCode;

  /// Account title (e.g. 'Honorarium & Examination Fees')
  final String accountName;

  /// Financial/operating calendar year
  final int? operatingYear;

  final bool isActive;

  @override
  String toString() => '$costCentreCode / $budgetCode ($facultyId)';
}
