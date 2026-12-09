import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// One example from the backend's API contract (see
/// `test/fixtures/contract/README.md`), decoded.
Object? contractExample(String name) =>
    jsonDecode(File('test/fixtures/contract/$name.json').readAsStringSync());

/// The contract example [name] as a JSON object.
Map<String, Object?> contractObject(String name) =>
    contractExample(name)! as Map<String, Object?>;

/// Checks that [actual] has the shape of the contract [example]: exactly the
/// same keys at every level, values of the same JSON type, and `null` only
/// where the contract shows `null` (in any item of a list).
void expectContractShape(Object? actual, Object? example) {
  final problems = <String>[];
  _check(actual, [example], r'$', problems);
  expect(problems, isEmpty, reason: 'differs from the contract example');
}

void _check(
  Object? actual,
  List<Object?> examples,
  String path,
  List<String> problems,
) {
  final known = examples.where((e) => e != null).toList();
  if (actual == null) {
    if (!examples.contains(null)) problems.add('$path is null');
    return;
  }
  if (known.isEmpty) {
    // The contract only shows null here (e.g. `confidence_score`): any
    // plain value is fine, but not an object or a list.
    if (actual is Map || actual is List) problems.add('$path is not a value');
    return;
  }
  switch (actual) {
    case final Map<String, Object?> map:
      final maps = known.whereType<Map<String, Object?>>().toList();
      if (maps.length != known.length) {
        problems.add('$path is an object');
        return;
      }
      final keys = {for (final m in maps) ...m.keys};
      for (final key in map.keys) {
        if (!keys.contains(key)) problems.add('$path.$key is not in contract');
      }
      for (final key in keys) {
        if (!map.containsKey(key)) {
          problems.add('$path.$key is missing');
          continue;
        }
        _check(
          map[key],
          [for (final m in maps) m[key]],
          '$path.$key',
          problems,
        );
      }
    case final List<Object?> list:
      final lists = known.whereType<List<Object?>>().toList();
      if (lists.length != known.length) {
        problems.add('$path is a list');
        return;
      }
      final items = [for (final l in lists) ...l];
      if (items.isEmpty) return;
      for (final (i, item) in list.indexed) {
        _check(item, items, '$path[$i]', problems);
      }
    default:
      String kind(Object? v) => switch (v) {
        String() => 'string',
        num() => 'number',
        bool() => 'bool',
        _ => 'other',
      };
      if (!known.any((e) => kind(e) == kind(actual))) {
        problems.add('$path is a ${kind(actual)}, not a ${kind(known.first)}');
      }
  }
}
