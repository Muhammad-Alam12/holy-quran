import 'package:get/get.dart';

import '../../data/dua_models.dart';
import '../../data/dua_repository.dart';
import 'duas_controller.dart';

class DuaReaderController extends GetxController {
  DuaReaderController(this.repo);

  final DuaRepository repo;

  late final int duaId;

  /// Line to scroll to and mark (from the app-wide text search), if any.
  int? focusLine;
  final Rxn<DuaText> text = Rxn<DuaText>();
  final RxBool isLoading = true.obs;
  final RxnString error = RxnString();

  @override
  void onInit() {
    super.onInit();
    final args = (Get.arguments as Map?) ?? const {};
    duaId = args['id'] as int? ?? 1;
    focusLine = args['line'] as int?;
    _load();
  }

  Future<void> _load() async {
    try {
      text.value = await repo.loadText(duaId);
      Get.find<DuasController>().markOpened(duaId);
    } catch (_) {
      error.value = 'Could not open this text.'.tr;
    } finally {
      isLoading.value = false;
    }
  }
}
