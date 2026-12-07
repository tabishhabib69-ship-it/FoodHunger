/// Android/iOS: the SDK reads the key natively; without a key there is no map.
Future<bool> loadMapsScript(String key) async => key.isNotEmpty;
