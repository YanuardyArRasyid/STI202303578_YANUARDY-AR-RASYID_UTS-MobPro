import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/event.dart';
import '../services/storage_service.dart';
import 'add_event_page.dart';
import 'detail_page.dart';
import 'media_tab.dart';

class EventHomePage extends StatefulWidget {
  @override
  _EventHomePageState createState() => _EventHomePageState();
}

class _EventHomePageState extends State<EventHomePage> {
  List<EventModel> _events = [];
  bool _loading = true;

  final Color primaryBlue = const Color(0xFF5B9EFF);
  final Color background = const Color(0xFFF7F9FC);

  @override
  void initState() {
    super.initState();
    _loadEvents();
  }

  Future<void> _loadEvents() async {
    setState(() => _loading = true);
    final events = await StorageService.readEvents();
    setState(() {
      _events = events..sort((a, b) => a.dateTime.compareTo(b.dateTime));
      _loading = false;
    });
  }

  Future<void> _addOrUpdate(EventModel event) async {
    final idx = _events.indexWhere((e) => e.id == event.id);
    if (idx >= 0)
      _events[idx] = event;
    else
      _events.add(event);
    await StorageService.writeEvents(_events);
    await _loadEvents();
  }

  Future<void> _delete(String id) async {
    _events.removeWhere((e) => e.id == id);
    await StorageService.writeEvents(_events);
    await _loadEvents();
  }

  void _openAdd([EventModel? e]) async {
    final result = await Navigator.push<EventModel>(
      context,
      MaterialPageRoute(builder: (_) => AddEventPage(event: e)),
    );
    if (result != null) {
      await _addOrUpdate(result);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Event tersimpan')),
      );
    }
  }

  void _openDetail(EventModel e) {
    Navigator.push(
        context, MaterialPageRoute(builder: (_) => EventDetailPage(event: e)));
  }

  int _selectedIndex = 0;

  final List<Widget> _tabs = [];

  @override
  Widget build(BuildContext context) {
    _tabs.clear();
    _tabs.addAll([
      _buildEventList(),
      AddEventTabLauncher(onSave: _addOrUpdate),
      MediaTab(events: _events),
    ]);

    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        title: const Text(
          'My Event Planner',
          style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 0.5),
        ),
        centerTitle: true,
        elevation: 0,
        backgroundColor: primaryBlue,
      ),
      body: SafeArea(
        child: IndexedStack(
          index: _selectedIndex,
          children: _tabs,
        ),
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              blurRadius: 8,
              color: Colors.black.withOpacity(0.1),
              offset: const Offset(0, -1),
            ),
          ],
        ),
        child: BottomNavigationBar(
          currentIndex: _selectedIndex,
          selectedItemColor: primaryBlue,
          unselectedItemColor: Colors.grey,
          showUnselectedLabels: true,
          backgroundColor: Colors.white,
          elevation: 0,
          onTap: (index) => setState(() => _selectedIndex = index),
          items: const [
            BottomNavigationBarItem(
                icon: Icon(Icons.list_alt_rounded), label: 'Daftar'),
            BottomNavigationBarItem(
                icon: Icon(Icons.add_circle_outline_rounded), label: 'Tambah'),
            BottomNavigationBarItem(
                icon: Icon(Icons.perm_media_rounded), label: 'Media'),
          ],
        ),
      ),
      floatingActionButton: _selectedIndex == 0
          ? FloatingActionButton.extended(
              onPressed: () => _openAdd(),
              label: const Text("Tambah Event"),
              icon: const Icon(Icons.add),
              backgroundColor: primaryBlue,
            )
          : null,
    );
  }

  Widget _buildEventList() {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_events.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32.0),
          child: SingleChildScrollView(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: const [
                Icon(Icons.event_busy, size: 80, color: Colors.grey),
                SizedBox(height: 16),
                Text(
                  "Belum ada event yang tersimpan",
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  "Yuk tambahkan acara pertamamu!",
                  style: TextStyle(color: Colors.black54, fontSize: 16),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      );
    }

    return ListView.builder(
      physics: const BouncingScrollPhysics(),
      itemCount: _events.length,
      itemBuilder: (context, i) {
        final e = _events[i];
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          child: Card(
            color: Colors.white,
            elevation: 4,
            shadowColor: primaryBlue.withOpacity(0.3),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            child: ListTile(
              onTap: () => _openDetail(e),
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              title: Text(
                e.title,
                style:
                    const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              subtitle: Text(
                '${e.category} • ${DateFormat.yMMMd().add_jm().format(e.dateTime)}',
                style: const TextStyle(fontSize: 13),
              ),
              trailing: PopupMenuButton<String>(
                icon: const Icon(Icons.more_vert),
                onSelected: (v) async {
                  if (v == 'edit') _openAdd(e);
                  if (v == 'delete') {
                    final confirm = await showDialog<bool>(
                      context: context,
                      builder: (_) => AlertDialog(
                        title: const Text('Hapus Event'),
                        content: Text('Yakin ingin menghapus "${e.title}"?'),
                        actions: [
                          TextButton(
                              onPressed: () => Navigator.pop(context, false),
                              child: const Text('Batal')),
                          ElevatedButton(
                              onPressed: () => Navigator.pop(context, true),
                              style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.redAccent),
                              child: const Text('Hapus')),
                        ],
                      ),
                    );
                    if (confirm == true) _delete(e.id);
                  }
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'edit', child: Text('Edit')),
                  PopupMenuItem(value: 'delete', child: Text('Hapus')),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
