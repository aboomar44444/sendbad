import 'dart:io';
import 'package:excel/excel.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

void main() => runApp(const RasdiApp());

class RasdiApp extends StatelessWidget {
  const RasdiApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'رَصْدي',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF176B87)),
        useMaterial3: true,
        fontFamily: 'Arial',
      ),
      home: const RasdiHome(),
    );
  }
}

class StudentRow {
  StudentRow(this.serial);
  final int serial;
  String name = '';
  String seat = '';
  final homework = TextEditingController();
  final weekly = TextEditingController();
  final conduct = TextEditingController();
  final first = TextEditingController();
  final second = TextEditingController();

  int? _number(String raw) {
    const arabic = '٠١٢٣٤٥٦٧٨٩';
    const persian = '۰۱۲۳۴۵۶۷۸۹';
    var value = raw.trim();
    for (var i = 0; i < 10; i++) {
      value = value.replaceAll(arabic[i], '$i').replaceAll(persian[i], '$i');
    }
    return int.tryParse(value);
  }

  int? get h => _number(homework.text);
  int? get w => _number(weekly.text);
  int? get c => _number(conduct.text);
  int? get f => _number(first.text);
  int? get s => _number(second.text);
  int get evaluations => (f ?? 0) + (s ?? 0);
  int get yearWork => (h ?? 0) + (w ?? 0) + (c ?? 0) + evaluations;

  bool get valid {
    final values = [h, w, c, f, s];
    const limits = [10, 20, 10, 15, 15];
    for (var i = 0; i < values.length; i++) {
      final v = values[i];
      if (v != null && (v < 0 || v > limits[i])) return false;
    }
    return true;
  }

  void dispose() {
    homework.dispose(); weekly.dispose(); conduct.dispose();
    first.dispose(); second.dispose();
  }
}

class RasdiHome extends StatefulWidget {
  const RasdiHome({super.key});
  @override
  State<RasdiHome> createState() => _RasdiHomeState();
}

class _RasdiHomeState extends State<RasdiHome> {
  final picker = ImagePicker();
  final rows = List.generate(41, (i) => StudentRow(i + 1));
  File? sheetPhoto;
  String school = 'اسم المدرسة';
  String subject = 'المادة';
  String grade = 'الصف';
  String classroom = 'الفصل';

  Future<void> capture() async {
    final x = await picker.pickImage(
      source: ImageSource.camera,
      imageQuality: 92,
      preferredCameraDevice: CameraDevice.rear,
    );
    if (x != null) setState(() => sheetPhoto = File(x.path));
  }

  Future<void> exportExcel() async {
    final excel = Excel.createExcel();
    final sheet = excel['رصد الدرجات'];
    excel.delete('Sheet1');

    final headers = [
      'م', 'اسم الطالب', 'رقم الجلوس', 'واجب منزلي (10)',
      'تقييم أسبوعي (20)', 'سلوك ومواظبة (10)', 'تقييم أول (15)',
      'تقييم ثانٍ (15)', 'مجموع التقييمين (30)', 'مجموع أعمال السنة (70)'
    ];
    sheet.appendRow(headers.map((e) => TextCellValue(e)).toList());

    for (final r in rows) {
      sheet.appendRow([
        IntCellValue(r.serial),
        TextCellValue(r.name),
        TextCellValue(r.seat),
        _cell(r.h), _cell(r.w), _cell(r.c), _cell(r.f), _cell(r.s),
        IntCellValue(r.evaluations),
        IntCellValue(r.yearWork),
      ]);
    }
    final bytes = excel.encode();
    if (bytes == null) {
      _message('تعذر إنشاء ملف Excel');
      return;
    }
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/Rasdi_Grades.xlsx');
    await file.writeAsBytes(bytes, flush: true);
    await Share.shareXFiles(
      [XFile(file.path, mimeType: 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet')],
      text: 'كشف رصد الدرجات - رَصْدي',
    );
  }

  CellValue _cell(int? value) => value == null ? TextCellValue('') : IntCellValue(value);

  void _message(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> editStudent(StudentRow row) async {
    final name = TextEditingController(text: row.name);
    final seat = TextEditingController(text: row.seat);
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('بيانات الطالب رقم ${row.serial}'),
        content: Directionality(
          textDirection: TextDirection.rtl,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(controller: name, decoration: const InputDecoration(labelText: 'اسم الطالب')),
            TextField(controller: seat, decoration: const InputDecoration(labelText: 'رقم الجلوس'), keyboardType: TextInputType.number),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء')),
          FilledButton(onPressed: () {
            setState(() { row.name = name.text.trim(); row.seat = seat.text.trim(); });
            Navigator.pop(context);
          }, child: const Text('حفظ')),
        ],
      ),
    );
    name.dispose(); seat.dispose();
  }

  Widget scoreField(String label, TextEditingController controller, int max) {
    return SizedBox(
      width: 62,
      child: TextField(
        controller: controller,
        textAlign: TextAlign.center,
        keyboardType: TextInputType.number,
        decoration: InputDecoration(
          labelText: label,
          helperText: 'من $max',
          isDense: true,
          border: const OutlineInputBorder(),
          contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
        ),
        onChanged: (_) => setState(() {}),
      ),
    );
  }

  @override
  void dispose() {
    for (final r in rows) { r.dispose(); }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final invalid = rows.where((r) => !r.valid).length;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('رَصْدي | رصد التقييمات'),
          centerTitle: true,
          actions: [IconButton(onPressed: capture, tooltip: 'تصوير الكشف', icon: const Icon(Icons.camera_alt_outlined))],
        ),
        body: ListView(
          padding: const EdgeInsets.all(12),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  const Text('بيانات الكشف', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Wrap(spacing: 8, runSpacing: 8, children: [
                    _metaField('المدرسة', school, (v) => school = v),
                    _metaField('المادة', subject, (v) => subject = v),
                    _metaField('الصف', grade, (v) => grade = v),
                    _metaField('الفصل', classroom, (v) => classroom = v),
                  ]),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(onPressed: capture, icon: const Icon(Icons.document_scanner_outlined), label: const Text('تصوير كشف الرصد')),
                  if (sheetPhoto != null) ...[
                    const SizedBox(height: 8),
                    ClipRRect(borderRadius: BorderRadius.circular(10), child: Image.file(sheetPhoto!, height: 170, fit: BoxFit.contain)),
                    const Text('تم إرفاق الصورة. قراءة الدرجات آليًا ستضاف في مرحلة OCR التالية؛ أدخل الدرجات أو راجعها يدويًا في هذه النسخة.', style: TextStyle(fontSize: 12)),
                  ],
                ]),
              ),
            ),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('كشف الطلاب والدرجات', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Text('عدد الصفوف: 41  •  خانات الدرجات تقبل الأرقام العربية مثل ١٥ أو 15'),
                  if (invalid > 0) Text('تنبيه: توجد درجات تتجاوز النهاية العظمى في $invalid صفوف.', style: const TextStyle(color: Colors.red)),
                ]),
              ),
            ),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                columnSpacing: 12,
                headingRowHeight: 62,
                columns: const [
                  DataColumn(label: Text('م')),
                  DataColumn(label: Text('اسم الطالب')),
                  DataColumn(label: Text('جلوس')),
                  DataColumn(label: Text('واجب\n10')),
                  DataColumn(label: Text('أسبوعي\n20')),
                  DataColumn(label: Text('سلوك\n10')),
                  DataColumn(label: Text('أول\n15')),
                  DataColumn(label: Text('ثانٍ\n15')),
                  DataColumn(label: Text('مجموع\n30')),
                  DataColumn(label: Text('أعمال السنة\n70')),
                ],
                rows: rows.map((r) => DataRow(cells: [
                  DataCell(Text('${r.serial}')),
                  DataCell(
                    SizedBox(width: 145, child: InkWell(
                      onTap: () => editStudent(r),
                      child: Text(r.name.isEmpty ? 'إضافة اسم الطالب' : r.name, overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: r.name.isEmpty ? Colors.blueGrey : null)),
                    )),
                  ),
                  DataCell(SizedBox(width: 62, child: InkWell(onTap: () => editStudent(r), child: Text(r.seat.isEmpty ? '—' : r.seat)))),
                  DataCell(scoreField('واجب', r.homework, 10)),
                  DataCell(scoreField('أسبوعي', r.weekly, 20)),
                  DataCell(scoreField('سلوك', r.conduct, 10)),
                  DataCell(scoreField('أول', r.first, 15)),
                  DataCell(scoreField('ثانٍ', r.second, 15)),
                  DataCell(Text('${r.evaluations}')),
                  DataCell(Text('${r.yearWork}', style: const TextStyle(fontWeight: FontWeight.bold))),
                ])).toList(),
              ),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: exportExcel,
              icon: const Icon(Icons.file_download_outlined),
              label: const Padding(padding: EdgeInsets.all(12), child: Text('تصدير كشف Excel')),
            ),
            const SizedBox(height: 8),
            const Text('ملاحظة: هذه نسخة تأسيسية. التصوير يعمل، أما قراءة الخط اليدوي تلقائيًا وربط الأسماء المطبوعة فستنفذ بعد معايرة النموذج على صور كشوف فعلية.', textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: Colors.black54)),
          ],
        ),
      ),
    );
  }

  Widget _metaField(String label, String initial, ValueChanged<String> save) {
    return SizedBox(
      width: 145,
      child: TextFormField(
        initialValue: initial,
        decoration: InputDecoration(labelText: label, border: const OutlineInputBorder(), isDense: true),
        onChanged: save,
      ),
    );
  }
}
