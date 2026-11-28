import 'package:flutter_test/flutter_test.dart';
import 'package:oyun_alan_bolme/oyun_alan_bolme.dart';
import 'package:studio_core/core/level_plan.dart';

/// QA kural testi (Shikaku / Alan Bölme, Nikoli kuralları): her sayı tam bir
/// dikdörtgende, dikdörtgenin alanı sayıya eşit, dikdörtgenler tahtayı
/// boşluksuz ve çakışmasız kaplar; bölümün çözümü tektir.
int independentCount(int w, int h, Map<int, int> clues) {
  final covered = List<int>.filled(w * h, -1);
  var found = 0, nodes = 0;
  // Her sayı için olası dikdörtgenler (başka sayı içermeyen).
  final cands = <int, List<List<int>>>{};
  for (final e in clues.entries) {
    final cx = e.key % w, cy = e.key ~/ w, a = e.value;
    final out = <List<int>>[];
    for (var rw = 1; rw <= a; rw++) {
      if (a % rw != 0) continue;
      final rh = a ~/ rw;
      for (var x0 = cx - rw + 1; x0 <= cx; x0++) {
        for (var y0 = cy - rh + 1; y0 <= cy; y0++) {
          if (x0 < 0 || y0 < 0 || x0 + rw > w || y0 + rh > h) continue;
          final cells = [for (var y = y0; y < y0 + rh; y++) for (var x = x0; x < x0 + rw; x++) y * w + x];
          if (cells.any((c) => c != e.key && clues.containsKey(c))) continue;
          out.add(cells);
        }
      }
    }
    cands[e.key] = out;
  }
  final keys = clues.keys.toList();
  void go(int k) {
    if (found >= 2 || ++nodes > 2000000) return;
    if (k == keys.length) {
      if (!covered.contains(-1)) found++;
      return;
    }
    for (final cells in cands[keys[k]]!) {
      if (cells.any((c) => covered[c] >= 0)) continue;
      for (final c in cells) {
        covered[c] = k;
      }
      go(k + 1);
      for (final c in cells) {
        covered[c] = -1;
      }
    }
  }

  go(0);
  return nodes > 2000000 ? -1 : found;
}

void main() {
  final rules = AreaRules();
  final planner = LevelPlanner(gameId: rules.gameId, optionalMechanics: rules.optionalMechanics);
  test('her bölümün tek çözümü var, saklı çözüm kurala uyar', () {
    var rawNonUnique = 0;
    for (final lv in [1, 2, 3, 4, 5, 6, 8, 10, 15, 20, 40, 75, 120, 300, 800, 2000, 7000, 20000, 60000, 99000]) {
      final spec = planner.spec(lv);
      if (!generateAreaLevel(spec).unique) rawNonUnique++;
      final gl = rules.build(spec);
      final l = gl.puzzle;
      expect(gl.validation.ok, isTrue, reason: 'bölüm $lv');
      final c = independentCount(l.w, l.h, l.clues);
      expect(c, 1, reason: 'bölüm $lv ${l.w}x${l.h}: $c çözüm');
      final g = AreaGame(l)..rects = [...l.solution];
      expect(g.won, isTrue);
    }
    // ignore: avoid_print
    print('QA alan-bolme: ilk üretimde tek çözümsüz bölüm sayısı $rawNonUnique/20');
  });

  test('kural dışı bölme kabul edilmez, kurala uyan her bölme kabul edilir', () {
    final l = rules.build(planner.spec(30)).puzzle;
    final g = AreaGame(l)..rects = [...l.solution];
    expect(g.won, isTrue);
    // bir dikdörtgeni çıkar: tahta kaplanmamış
    final g2 = AreaGame(l)..rects = [...l.solution]..rects.removeLast();
    expect(g2.won, isFalse);
  });
}
