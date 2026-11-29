class DriverPreferences {
  final bool biometricEnabled;
  final bool autoFlashEnabled;
  final String language;

  const DriverPreferences({
    this.biometricEnabled = true,
    this.autoFlashEnabled = true,
    this.language = 'EN',
  });

  DriverPreferences copyWith({
    bool? biometricEnabled,
    bool? autoFlashEnabled,
    String? language,
  }) {
    return DriverPreferences(
      biometricEnabled: biometricEnabled ?? this.biometricEnabled,
      autoFlashEnabled: autoFlashEnabled ?? this.autoFlashEnabled,
      language: language ?? this.language,
    );
  }
}
