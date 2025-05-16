import 'dart:io';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:open_file/open_file.dart';
import 'package:path/path.dart' as path;

class PDFScreen extends StatefulWidget {
  const PDFScreen({Key? key}) : super(key: key);

  @override
  State<PDFScreen> createState() => _PDFScreenState();
}

class _PDFScreenState extends State<PDFScreen> {
  final _supabase = Supabase.instance.client;
  final _searchCtrl = TextEditingController();

  List<FileObject> _allFiles = [];
  List<FileObject> _filtered = [];
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadFiles();
  }

  Future<void> _loadFiles() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final result =
          await _supabase.storage.from('pdf-files').list(path: 'documents');

      _allFiles = result;
      _filtered = List.from(result);
      _searchCtrl.clear();
    } catch (e) {
      setState(() {
        _error = 'Failed to load files: $e';
      });
    } finally {
      setState(() {
        _loading = false;
      });
    }
  }

  void _filter(String q) {
    setState(() {
      if (q.isEmpty) {
        _filtered = List.from(_allFiles);
      } else {
        _filtered = _allFiles
            .where((f) => f.name.toLowerCase().contains(q.toLowerCase()))
            .toList();
      }
    });
  }

  Future<void> _showFileOptions(FileObject file) async {
    showModalBottomSheet(
      context: context,
      builder: (_) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.visibility),
              title: const Text('View File'),
              onTap: () {
                Navigator.pop(context);
                _viewFile(file);
              },
            ),
            ListTile(
              leading: const Icon(Icons.download),
              title: const Text('Download'),
              onTap: () {
                Navigator.pop(context);
                _downloadFile(file);
              },
            ),
            ListTile(
              leading: const Icon(Icons.close),
              title: const Text('Cancel'),
              onTap: () => Navigator.pop(context),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _viewFile(FileObject file) async {
    try {
      final url = _supabase.storage
          .from('pdf-files')
          .getPublicUrl('documents/${file.name}');

      final response = await http.get(Uri.parse(url));
      final dir = await getTemporaryDirectory();
      final filePath = path.join(dir.path, file.name);

      final localFile = File(filePath);
      await localFile.writeAsBytes(response.bodyBytes);

      await OpenFile.open(localFile.path);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error opening file: $e')),
      );
    }
  }

  Future<void> _downloadFile(FileObject file) async {
    try {
      final url = _supabase.storage
          .from('pdf-files')
          .getPublicUrl('documents/${file.name}');

      final response = await http.get(Uri.parse(url));

      final downloadsDir = Directory('/storage/emulated/0/Download');
      if (!downloadsDir.existsSync()) {
        await downloadsDir.create(recursive: true);
      }

      final localFile = File(path.join(downloadsDir.path, file.name));
      await localFile.writeAsBytes(response.bodyBytes);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Downloaded to Downloads/${file.name}')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Download error: $e')),
      );
    }
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        children: [
          // top bar
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                const Expanded(child: SizedBox()),
                IconButton(
                  icon: const Icon(Icons.refresh),
                  onPressed: _loadFiles,
                  tooltip: 'Reload file list',
                ),
              ],
            ),
          ),

          // search bar
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TextField(
              controller: _searchCtrl,
              onChanged: _filter,
              decoration: InputDecoration(
                hintText: 'Search files…',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(30),
                ),
              ),
            ),
          ),

          const SizedBox(height: 8),

          // file list
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                    ? Center(child: Text(_error!))
                    : ListView.separated(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        itemCount: _filtered.length,
                        separatorBuilder: (_, __) => const Divider(height: 1),
                        itemBuilder: (_, idx) {
                          final file = _filtered[idx];
                          return ListTile(
                            leading: const Icon(Icons.picture_as_pdf,
                                color: Colors.red),
                            title: Text(file.name),
                            onTap: () => _showFileOptions(file),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}
