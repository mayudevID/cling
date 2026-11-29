enum AppFlavor {
  prod,
  dev;

  static AppFlavor fromNative(String? value) {
    return switch (value) {
      'prod' => AppFlavor.prod,
      'dev' => AppFlavor.dev,
      null || '' => throw StateError(
          'No application flavor was supplied by the native build. '
          'Build with --flavor prod or --flavor dev.',
        ),
      _ => throw StateError('Unsupported application flavor "$value".'),
    };
  }
}
