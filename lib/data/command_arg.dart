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

    var arg = val;

    // 外部で登録された全processorを順に適用
    for (final processor in _processors) {
      arg = processor(arg);
    }

    return arg;
  }
}
