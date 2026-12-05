abstract final class FeatureFlags {
  // Mantém a implementação preservada até existir um processo responsável
  // pela análise e certificação dos pratos.
  static const nutritionalBadges = bool.fromEnvironment(
    'FEATURE_NUTRITIONAL_BADGES',
    defaultValue: false,
  );
}
