import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shia_companion/features/tasbeeh/tasbeeh_controller.dart';

Future<TasbeehController> make() async {
  final prefs = await SharedPreferences.getInstance();
  final c = TasbeehController(prefs: prefs, hapticsEnabled: false);
  c.onInit();
  return c;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    Get.reset();
    SharedPreferences.setMockInitialValues({});
  });

  test('Tasbih of Fatima auto-advances 34 / 33 / 33 and completes', () async {
    final c = await make();
    expect(c.presetId.value, 'fatima');
    for (var i = 0; i < 34; i++) {
      c.increment();
    }
    expect(c.step.value, 1);
    expect(c.count.value, 0);
    for (var i = 0; i < 33; i++) {
      c.increment();
    }
    expect(c.step.value, 2);
    for (var i = 0; i < 33; i++) {
      c.increment();
    }
    expect(c.completed.value, isTrue);
    expect(c.total.value, 100);
    expect(c.todayCount, 100);
    expect(c.todayRounds, 1);
    // A tap after completion starts a new round and counts once.
    c.increment();
    expect(c.completed.value, isFalse);
    expect(c.step.value, 0);
    expect(c.count.value, 1);
    expect(c.total.value, 101);
  });

  test('state survives a restart with no lost or duplicated counts', () async {
    final c = await make();
    for (var i = 0; i < 40; i++) {
      c.increment();
    }
    final again = await make();
    expect(again.step.value, c.step.value);
    expect(again.count.value, 6);
    expect(again.total.value, 40);
    expect(again.todayCount, 40);
  });

  test('undo reverts exactly one tap, including step changes', () async {
    final c = await make();
    for (var i = 0; i < 34; i++) {
      c.increment();
    }
    expect(c.step.value, 1);
    c.undo();
    expect(c.step.value, 0);
    expect(c.count.value, 33);
    expect(c.total.value, 33);
    expect(c.todayCount, 33);
    final again = await make();
    expect(again.total.value, 33);
  });

  test('reset keeps totals and can be undone', () async {
    final c = await make();
    for (var i = 0; i < 5; i++) {
      c.increment();
    }
    c.reset();
    expect(c.count.value, 0);
    expect(c.total.value, 5);
    c.undo();
    expect(c.count.value, 5);
    expect(c.total.value, 5);
  });

  test('targets 33/34/100/1000 and free count for single presets', () async {
    final c = await make();
    c.select('salawat');
    expect(c.target, 100);
    c.setTarget(33);
    for (var i = 0; i < 33; i++) {
      c.increment();
    }
    expect(c.completed.value, isTrue);
    c.setTarget(1000);
    expect(c.target, 1000);
    c.select('free');
    for (var i = 0; i < 150; i++) {
      c.increment();
    }
    expect(c.completed.value, isFalse);
    expect(c.count.value, 150);
  });

  test('custom tasbeeh is saved and restored', () async {
    final c = await make();
    final p = await c.addCustom('Ya Allah', 'يا الله', 34);
    expect(c.presetId.value, p.id);
    final again = await make();
    expect(again.custom.single.name, 'Ya Allah');
    expect(again.presetId.value, p.id);
    expect(again.target, 34);
    await again.deleteCustom(p.id);
    expect(again.presetId.value, 'fatima');
  });
}
