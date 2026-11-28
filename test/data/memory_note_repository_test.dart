import 'package:flutter_test/flutter_test.dart';
import 'package:linked_notes/data/memory_note_repository.dart';

// ignore: always_use_package_imports
import 'repository_contract.dart';

void main() {
  group('MemoryNoteRepository', () {
    runRepositoryContract(() async => MemoryNoteRepository());
  });
}
