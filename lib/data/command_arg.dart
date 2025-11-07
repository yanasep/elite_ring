class CommandArg {
  final Map<String, dynamic> _argMap;

  /// 外部から追加できる文字列変換関数のリスト
  final List<String Function(String)> _processors = [];

  CommandArg(this._argMap);
  // CommandArg.from(CommandArg other) : _argMap = Map.from(other._argMap);

  /// 変換関数を追加する
  void addProcessor(String Function(String) processor) {
    _processors.add(processor);
  }

  String? get(String key) {
    final val = _argMap[key] as String?;
    if (val == null) return null;

    return _processString(val);
  }
  
  T? getAs<T>(String key) {
    return _argMap[key] as T?;
  }

  List<String> getList(String key) {

    final list = _argMap[key] as List<dynamic>?;
    if (list == null) return List<String>.empty();

    final result = <String>[];
    for (final item in list) {
      final val = item as String?;
      if (val == null) continue;
      result.add(_processString(val));
    }

    return result;
  }

  String _processString(String value) {
    for (final processor in _processors) {
      value = processor(value);
    }

    return value;
  }
}
