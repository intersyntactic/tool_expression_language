import 'dart:io';

void main() async {
  File inFile = File('../third_party/unicode/18.0.0/UnicodeData.txt');
  List<String> lines = await inFile.readAsLines();
  Map<int, int> toLower = Map<int, int>();
  for (String line in lines) {
    List<String> chars = line.split(';');
    if (chars[13].isNotEmpty) {
      toLower[int.parse(chars[0], radix: 16)] = int.parse(chars[13], radix: 16);
    }
  }

  print("const Map<int,int> toLowerMap = <int,int>{");
  for (final MapEntry(:key, :value) in toLower.entries) {
    print('  $key:$value,');
  }
  print('};');
}
