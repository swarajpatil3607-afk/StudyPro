import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

const ink = Color(0xFF101225);
const panel = Color(0xFF1B1E38);
const violet = Color(0xFF8B7CFF);
const mint = Color(0xFF68E0C0);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const StudyProApp());
}

class StudyProApp extends StatefulWidget {
  const StudyProApp({super.key});
  @override
  State<StudyProApp> createState() => _StudyProAppState();
}

class _StudyProAppState extends State<StudyProApp> {
  ThemeMode mode = ThemeMode.dark;
  void toggleTheme() => setState(() => mode = mode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark);

  @override
  Widget build(BuildContext context) => MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'StudyPro',
        themeMode: mode,
        theme: ThemeData(colorScheme: ColorScheme.fromSeed(seedColor: violet, brightness: Brightness.light), useMaterial3: true, scaffoldBackgroundColor: const Color(0xFFF6F5FC)),
        darkTheme: ThemeData.dark().copyWith(
          scaffoldBackgroundColor: ink,
          colorScheme: const ColorScheme.dark(primary: violet, secondary: mint, surface: panel),
          snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
          inputDecorationTheme: InputDecorationTheme(filled: true, fillColor: panel, border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none)),
        ),
        home: HomeShell(onToggleTheme: toggleTheme, isDark: mode == ThemeMode.dark),
      );
}

class StudyTask {
  StudyTask(this.title, {this.done = false, this.dueDate});
  String title;
  bool done;
  DateTime? dueDate;
  Map<String, dynamic> toJson() => {'title': title, 'done': done, 'dueDate': dueDate?.toIso8601String()};
  factory StudyTask.fromJson(Map<String, dynamic> j) => StudyTask(j['title'] ?? '', done: j['done'] ?? false, dueDate: j['dueDate'] == null ? null : DateTime.tryParse(j['dueDate']));
}

class HomeShell extends StatefulWidget {
  const HomeShell({super.key, required this.onToggleTheme, required this.isDark});
  final VoidCallback onToggleTheme;
  final bool isDark;
  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int tab = 0;
  final tasks = <StudyTask>[];
  final notes = <String>[];
  final activityDays = <String>{};
  int focusMinutes = 25;
  int remaining = 25 * 60;
  int sessions = 0;
  Timer? ticker;
  bool running = false;
  bool loading = true;
  final noteController = TextEditingController();
  String get todayKey => _dayKey(DateTime.now());
  String _dayKey(DateTime d) => '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  @override
  void initState() { super.initState(); _load(); }
  Future<void> _load() async {
    final p = await SharedPreferences.getInstance();
    final rawTasks = p.getString('tasks_v2') ?? p.getString('tasks');
    final rawNotes = p.getStringList('notes_v2') ?? p.getStringList('notes');
    if (!mounted) return;
    setState(() {
      if (rawTasks != null) {
        try { tasks.addAll((jsonDecode(rawTasks) as List).map((e) => StudyTask.fromJson(Map<String, dynamic>.from(e)))); } catch (_) {}
      }
      if (rawNotes != null) notes.addAll(rawNotes);
      sessions = p.getInt('sessions_v2') ?? p.getInt('sessions') ?? 0;
      activityDays.addAll(p.getStringList('activity_days') ?? const []);
      focusMinutes = p.getInt('focus_minutes') ?? 25;
      remaining = focusMinutes * 60;
      loading = false;
    });
  }
  Future<void> _save() async {
    final p = await SharedPreferences.getInstance();
    await p.setString('tasks_v2', jsonEncode(tasks.map((e) => e.toJson()).toList()));
    await p.setStringList('notes_v2', notes);
    await p.setInt('sessions_v2', sessions);
    await p.setStringList('activity_days', activityDays.toList());
    await p.setInt('focus_minutes', focusMinutes);
  }
  void _recordActivity() { activityDays.add(todayKey); }
  int get streak {
    var cursor = DateTime.now();
    if (!activityDays.contains(_dayKey(cursor))) cursor = cursor.subtract(const Duration(days: 1));
    var count = 0;
    while (activityDays.contains(_dayKey(cursor))) { count++; cursor = cursor.subtract(const Duration(days: 1)); }
    return count;
  }
  @override
  void dispose() { ticker?.cancel(); noteController.dispose(); super.dispose(); }

  void _toggleTimer() {
    if (running) { ticker?.cancel(); setState(() => running = false); return; }
    setState(() => running = true);
    ticker = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) { t.cancel(); return; }
      if (remaining <= 1) {
        t.cancel();
        setState(() { remaining = focusMinutes * 60; running = false; sessions++; _recordActivity(); });
        _save();
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Focus session complete. Great work!')));
      } else { setState(() => remaining--); }
    });
  }
  String get clock => '${(remaining ~/ 60).toString().padLeft(2, '0')}:${(remaining % 60).toString().padLeft(2, '0')}';

  Future<void> _addTask() async {
    final c = TextEditingController();
    DateTime? due = DateTime.now();
    final result = await showDialog<StudyTask>(context: context, builder: (dialogContext) => StatefulBuilder(builder: (context, refresh) => AlertDialog(
      title: const Text('Plan a study task'),
      content: Column(mainAxisSize: MainAxisSize.min, children: [TextField(controller: c, autofocus: true, decoration: const InputDecoration(hintText: 'e.g. Revise Biology chapter 3')), const SizedBox(height: 12), Row(children: [const Icon(Icons.calendar_today_outlined, size: 18), const SizedBox(width: 8), Expanded(child: Text(due == null ? 'No date selected' : 'Due ${due!.day}/${due!.month}/${due!.year}')), TextButton(onPressed: () async { final picked = await showDatePicker(context: context, initialDate: due ?? DateTime.now(), firstDate: DateTime(2020), lastDate: DateTime(2100)); if (picked != null) refresh(() => due = picked); }, child: const Text('Choose'))])]),
      actions: [TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancel')), FilledButton(onPressed: () { if (c.text.trim().isNotEmpty) Navigator.pop(dialogContext, StudyTask(c.text.trim(), dueDate: due)); }, child: const Text('Add task'))],
    )));
    c.dispose();
    if (result != null) { setState(() => tasks.add(result)); await _save(); }
  }
  void _setTaskDone(StudyTask task, bool value) { setState(() { task.done = value; if (value) _recordActivity(); }); _save(); }

  Future<void> _editNote({int? index}) async {
    final c = TextEditingController(text: index == null ? '' : notes[index]);
    final result = await showDialog<String>(context: context, builder: (ctx) => AlertDialog(title: Text(index == null ? 'New note' : 'Edit note'), content: TextField(controller: c, autofocus: true, minLines: 4, maxLines: 9, decoration: const InputDecoration(hintText: 'Write your note here...')), actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')), FilledButton(onPressed: () => Navigator.pop(ctx, c.text.trim()), child: const Text('Save'))]));
    c.dispose();
    if (result != null && result.isNotEmpty) { setState(() { if (index == null) { notes.insert(0, result); } else { notes[index] = result; } }); await _save(); }
  }

  @override
  Widget build(BuildContext context) {
    final pages = [_dashboard(), _focusPage(), _tasksPage(), _notesPage(), _progressPage()];
    return Scaffold(
      body: SafeArea(child: loading ? const Center(child: CircularProgressIndicator()) : pages[tab]),
      bottomNavigationBar: NavigationBar(backgroundColor: Theme.of(context).colorScheme.surface, selectedIndex: tab, onDestinationSelected: (v) => setState(() => tab = v), destinations: const [
        NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'Home'),
        NavigationDestination(icon: Icon(Icons.timer_outlined), selectedIcon: Icon(Icons.timer), label: 'Focus'),
        NavigationDestination(icon: Icon(Icons.checklist), label: 'Planner'),
        NavigationDestination(icon: Icon(Icons.sticky_note_2_outlined), label: 'Notes'),
        NavigationDestination(icon: Icon(Icons.insights), label: 'Progress'),
      ]),
    );
  }
  Widget _heading(String title, String subtitle) => Padding(padding: const EdgeInsets.fromLTRB(20, 22, 20, 16), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(title, style: const TextStyle(fontSize: 27, fontWeight: FontWeight.w800)), const SizedBox(height: 5), Text(subtitle, style: TextStyle(color: Theme.of(context).textTheme.bodyMedium?.color?.withOpacity(.65)))])), if (title == 'StudyPro') IconButton(onPressed: widget.onToggleTheme, tooltip: 'Toggle theme', icon: Icon(widget.isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined))]));
  Widget _card({required Widget child}) => Container(width: double.infinity, padding: const EdgeInsets.all(18), decoration: BoxDecoration(color: Theme.of(context).colorScheme.surface, borderRadius: BorderRadius.circular(22), border: Border.all(color: Theme.of(context).dividerColor.withOpacity(.12))), child: child);
  Widget _dashboard() => ListView(padding: const EdgeInsets.only(bottom: 20), children: [
    _heading('StudyPro', 'A little progress every day adds up.'),
    Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: _card(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Text('YOUR DAILY FOCUS', style: TextStyle(color: mint, letterSpacing: 1.2, fontSize: 11, fontWeight: FontWeight.bold)), const SizedBox(height: 12), const Text('Make today count.', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)), const SizedBox(height: 6), Text('$sessions focus sessions completed', style: TextStyle(color: Theme.of(context).textTheme.bodyMedium?.color?.withOpacity(.65))), const SizedBox(height: 16), SizedBox(width: double.infinity, child: FilledButton.icon(onPressed: () => setState(() => tab = 1), icon: const Icon(Icons.play_arrow), label: const Text('Start focusing')))]))),
    Padding(padding: const EdgeInsets.fromLTRB(16, 14, 16, 0), child: Row(children: [Expanded(child: _stat('Tasks left', '${tasks.where((t) => !t.done).length}', Icons.task_alt, violet)), const SizedBox(width: 10), Expanded(child: _stat('Day streak', '$streak days', Icons.local_fire_department, mint))])),
    Padding(padding: const EdgeInsets.fromLTRB(16, 10, 16, 0), child: _stat('Notes saved', '${notes.length}', Icons.edit_note, violet)),
    _heading('Today’s plan', 'Your next study steps'),
    Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: _card(child: tasks.where((t) => t.dueDate == null || _dayKey(t.dueDate!) == todayKey).isEmpty ? const Text('No tasks planned for today. Add one in Planner.', style: TextStyle(color: Colors.white70)) : Column(children: tasks.where((t) => t.dueDate == null || _dayKey(t.dueDate!) == todayKey).take(5).map((t) => CheckboxListTile(contentPadding: EdgeInsets.zero, value: t.done, activeColor: mint, title: Text(t.title, style: TextStyle(decoration: t.done ? TextDecoration.lineThrough : null)), onChanged: (v) => _setTaskDone(t, v ?? false)).copyWithDense()).toList()))),
  ]);
  Widget _stat(String label, String value, IconData icon, Color color) => _card(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Icon(icon, color: color), const SizedBox(height: 10), Text(value, style: const TextStyle(fontSize: 23, fontWeight: FontWeight.bold)), Text(label, style: TextStyle(color: Theme.of(context).textTheme.bodyMedium?.color?.withOpacity(.6), fontSize: 12))]));
  Widget _focusPage() => ListView(padding: const EdgeInsets.only(bottom: 24), children: [
    _heading('Focus room', 'One thing at a time. You’ve got this.'),
    Padding(padding: const EdgeInsets.all(16), child: _card(child: Column(children: [const SizedBox(height: 12), const Text('DEEP WORK', style: TextStyle(color: mint, letterSpacing: 2, fontWeight: FontWeight.bold)), const SizedBox(height: 24), SizedBox(width: 220, height: 220, child: Stack(alignment: Alignment.center, children: [SizedBox.expand(child: CircularProgressIndicator(value: remaining / (focusMinutes * 60), strokeWidth: 9, backgroundColor: Colors.grey.withOpacity(.15), color: violet)), Column(mainAxisAlignment: MainAxisAlignment.center, children: [Text(clock, style: const TextStyle(fontSize: 47, fontWeight: FontWeight.w700)), Text(running ? 'Stay in the zone' : 'Ready when you are', style: TextStyle(color: Theme.of(context).textTheme.bodyMedium?.color?.withOpacity(.6)))])])), const SizedBox(height: 24), Wrap(spacing: 8, children: [15, 25, 45, 60].map((m) => ChoiceChip(label: Text('${m}m'), selected: focusMinutes == m, onSelected: running ? null : (_) => setState(() { focusMinutes = m; remaining = m * 60; _save(); })).toList()), const SizedBox(height: 20), Row(mainAxisAlignment: MainAxisAlignment.center, children: [FilledButton.icon(onPressed: _toggleTimer, icon: Icon(running ? Icons.pause : Icons.play_arrow), label: Text(running ? 'Pause' : 'Start')), const SizedBox(width: 10), OutlinedButton(onPressed: () { ticker?.cancel(); setState(() { running = false; remaining = focusMinutes * 60; }); }, child: const Text('Reset'))]), const SizedBox(height: 12), Text('Choose a session length above', style: TextStyle(color: Theme.of(context).textTheme.bodyMedium?.color?.withOpacity(.55), fontSize: 12))]))),
  ]);
  Widget _tasksPage() => Column(children: [ _heading('Study planner', 'Organise tasks and due dates.'), Expanded(child: tasks.isEmpty ? const Center(child: Text('Your planner is empty. Add your first task.')) : ListView(padding: const EdgeInsets.symmetric(horizontal: 16), children: tasks.asMap().entries.map((e) => Card(color: Theme.of(context).colorScheme.surface, child: CheckboxListTile(value: e.value.done, activeColor: mint, title: Text(e.value.title, style: TextStyle(decoration: e.value.done ? TextDecoration.lineThrough : null)), subtitle: Text(e.value.dueDate == null ? (e.value.done ? 'Completed' : 'No due date') : 'Due ${e.value.dueDate!.day}/${e.value.dueDate!.month}/${e.value.dueDate!.year}'), secondary: IconButton(icon: const Icon(Icons.delete_outline), onPressed: () { setState(() => tasks.removeAt(e.key)); _save(); }), onChanged: (v) => _setTaskDone(e.value, v ?? false)))).toList())), Padding(padding: const EdgeInsets.all(16), child: SizedBox(width: double.infinity, child: FilledButton.icon(onPressed: _addTask, icon: const Icon(Icons.add), label: const Text('Add study task')))) ]);
  Widget _notesPage() => Column(children: [ _heading('My notes', 'Capture ideas before they disappear.'), Expanded(child: notes.isEmpty ? const Center(child: Text('Your saved notes will appear here.')) : ListView.builder(padding: const EdgeInsets.symmetric(horizontal: 16), itemCount: notes.length, itemBuilder: (_, i) => Card(color: Theme.of(context).colorScheme.surface, child: ListTile(leading: const Icon(Icons.description_outlined, color: violet), title: Text(notes[i], maxLines: 4, overflow: TextOverflow.ellipsis), onTap: () => _editNote(index: i), trailing: IconButton(icon: const Icon(Icons.delete_outline), onPressed: () { setState(() => notes.removeAt(i)); _save(); }))))), Padding(padding: const EdgeInsets.all(16), child: SizedBox(width: double.infinity, child: FilledButton.icon(onPressed: () => _editNote(), icon: const Icon(Icons.add), label: const Text('Create note')))) ]);
  Widget _progressPage() {
    final done = tasks.where((t) => t.done).length; final total = tasks.length; final ratio = total == 0 ? 0.0 : done / total;
    final todayDone = tasks.where((t) => t.done && t.dueDate != null && _dayKey(t.dueDate!) == todayKey).length;
    return ListView(padding: const EdgeInsets.only(bottom: 24), children: [ _heading('Your progress', 'Small steps make a big difference.'), Padding(padding: const EdgeInsets.all(16), child: _card(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Text('TASK COMPLETION', style: TextStyle(color: mint, letterSpacing: 1, fontWeight: FontWeight.bold, fontSize: 11)), const SizedBox(height: 18), Text('$done of $total tasks completed', style: const TextStyle(fontSize: 21, fontWeight: FontWeight.bold)), const SizedBox(height: 14), LinearProgressIndicator(value: ratio, minHeight: 10, borderRadius: BorderRadius.circular(20), backgroundColor: Colors.grey.withOpacity(.15), color: mint), const SizedBox(height: 8), Text('${(ratio * 100).round()}% complete', style: TextStyle(color: Theme.of(context).textTheme.bodyMedium?.color?.withOpacity(.6)))]))), Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: Row(children: [Expanded(child: _stat('Focus sessions', '$sessions', Icons.timer, violet)), const SizedBox(width: 10), Expanded(child: _stat('Current streak', '$streak days', Icons.local_fire_department, mint))])), Padding(padding: const EdgeInsets.fromLTRB(16, 10, 16, 0), child: _stat('Tasks due today', '$todayDone completed', Icons.today, violet)), Padding(padding: const EdgeInsets.all(16), child: Text('Your data stays on this device. Keep setting small, realistic goals.', style: TextStyle(color: Theme.of(context).textTheme.bodyMedium?.color?.withOpacity(.65)))) ]);
  }
}

extension on CheckboxListTile {
  CheckboxListTile copyWithDense() => CheckboxListTile(dense: true, contentPadding: contentPadding, value: value, activeColor: activeColor, title: title, subtitle: subtitle, onChanged: onChanged);
}
