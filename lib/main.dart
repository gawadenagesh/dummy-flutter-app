import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_web_plugins/url_strategy.dart';
import 'package:go_router/go_router.dart';

import 'l10n/app_localizations.dart';
import 'language_menu_button.dart';
import 'locale_controller.dart';
import 'policy_design_page.dart';
import 'policy_form_page.dart';
import 'task.dart';
import 'task_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  usePathUrlStrategy();
  await TaskRepository.init();
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key, this.repository});

  /// Overridable for tests; defaults to the real on-disk/web repository.
  final TaskRepository? repository;

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  // Created once so switching language (which rebuilds MyApp) doesn't reset
  // the current route.
  late final GoRouter _router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) =>
            TaskListPage(repository: widget.repository),
      ),
      GoRoute(
        path: '/policy',
        builder: (context, state) => const PolicyFormPage(),
      ),
      GoRoute(
        path: '/policy-design',
        builder: (context, state) => const PolicyDesignPage(),
      ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Locale>(
      valueListenable: LocaleController.locale,
      builder: (context, locale, _) {
        return MaterialApp.router(
          title: 'SQLite Tasks',
          theme: ThemeData(colorSchemeSeed: Colors.indigo, useMaterial3: true),
          locale: locale,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: _router,
        );
      },
    );
  }
}

class TaskListPage extends StatefulWidget {
  const TaskListPage({super.key, this.repository});

  final TaskRepository? repository;

  @override
  State<TaskListPage> createState() => _TaskListPageState();
}

class _TaskListPageState extends State<TaskListPage> {
  late final TaskRepository _repo = widget.repository ?? TaskRepository();
  final TextEditingController _controller = TextEditingController();
  List<Task> _tasks = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    final tasks = await _repo.getAll();
    setState(() {
      _tasks = tasks;
      _loading = false;
    });
  }

  Future<void> _addTask() async {
    final title = _controller.text.trim();
    if (title.isEmpty) return;
    await _repo.add(title);
    _controller.clear();
    await _refresh();
  }

  Future<void> _toggleDone(Task task) async {
    await _repo.setDone(task.id!, !task.done);
    await _refresh();
  }

  Future<void> _deleteTask(Task task) async {
    await _repo.delete(task.id!);
    await _refresh();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(
        title: Text(loc.tasksTitle),
        actions: [
          const LanguageMenuButton(),
          IconButton(
            icon: const Icon(Icons.shield_outlined),
            tooltip: loc.policyFormTooltip,
            onPressed: () => context.push('/policy'),
          ),
          IconButton(
            icon: const Icon(Icons.design_services_outlined),
            tooltip: loc.designFormTooltip,
            onPressed: () => context.push('/policy-design'),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _controller,
                          decoration: InputDecoration(
                            labelText: loc.newTaskLabel,
                            border: const OutlineInputBorder(),
                          ),
                          onSubmitted: (_) => _addTask(),
                        ),
                      ),
                      const SizedBox(width: 12),
                      FilledButton(
                        onPressed: _addTask,
                        child: Text(loc.addButton),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: _tasks.isEmpty
                      ? Center(child: Text(loc.noTasksMessage))
                      : ListView.builder(
                          itemCount: _tasks.length,
                          itemBuilder: (context, index) {
                            final task = _tasks[index];
                            return ListTile(
                              leading: Checkbox(
                                value: task.done,
                                onChanged: (_) => _toggleDone(task),
                              ),
                              title: Text(
                                task.title,
                                style: task.done
                                    ? const TextStyle(
                                        decoration: TextDecoration.lineThrough,
                                        color: Colors.grey,
                                      )
                                    : null,
                              ),
                              trailing: IconButton(
                                icon: const Icon(Icons.delete_outline),
                                onPressed: () => _deleteTask(task),
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
    );
  }
}
