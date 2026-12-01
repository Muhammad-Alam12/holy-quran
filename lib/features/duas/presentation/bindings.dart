import 'package:get/get.dart';

import '../data/dua_repository.dart';
import 'controllers/dua_reader_controller.dart';

class DuaReaderBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut(() => DuaReaderController(Get.find<DuaRepository>()));
  }
}
