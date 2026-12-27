class DriverPreferences {
  final bool biometricEnabled;
  final String language;

  const DriverPreferences({
    this.biometricEnabled = false,
    this.language = 'EN',
  });

  DriverPreferences copyWith({
    bool? biometricEnabled,
    String? language,
  }) {
    return DriverPreferences(
      biometricEnabled: biometricEnabled ?? this.biometricEnabled,
      language: language ?? this.language,
    );
  }
}
