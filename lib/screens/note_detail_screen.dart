import 'package:flutter/material.dart';
import 'dart:io';
import '../models/note.dart';
import '../utils/text_formatter.dart';
import '../database/database_helper.dart';

class NoteDetailScreen extends StatefulWidget {
  final Note note;

  const NoteDetailScreen({super.key, required this.note});

  @override
  State<NoteDetailScreen> createState() => _NoteDetailScreenState();
}

class _NoteDetailScreenState extends State<NoteDetailScreen> {
  late Note currentNote;
  final DatabaseHelper _databaseHelper = DatabaseHelper();

  @override
  void initState() {
    super.initState();
    currentNote = widget.note;
  }

  Future<void> _toggleChecklist(int lineIndex) async {
    try {
      final newDescription = TextFormatter.toggleChecklistAtPosition(
        currentNote.description,
        lineIndex,
      );

      final updatedNote = currentNote.copyWith(
        description: newDescription,
        updatedAt: DateTime.now(),
      );

      await _databaseHelper.updateNote(updatedNote);

      setState(() => currentNote = updatedNote);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Checklist updated'),
          backgroundColor: Colors.blueAccent,
          duration: Duration(seconds: 1),
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to update checklist: $e'),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final color = _getColorFromHex(currentNote.color);

    return Scaffold(
      backgroundColor: Colors.grey.shade100,
      appBar: AppBar(
        backgroundColor: color,
        elevation: 0,
        title: Text(
          currentNote.title,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit),
            tooltip: 'Edit Notes',
            onPressed: () => Navigator.pop(context, 'edit'),
          ),
          IconButton(
            icon: const Icon(Icons.delete),
            tooltip: 'Delete Notes',
            onPressed: _showDeleteConfirmation,
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: ListView(
          children: [
            _buildCard(
              context,
              title: 'Description',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ...TextFormatter.buildInteractiveFormattedText(
                    currentNote.description,
                    baseStyle: const TextStyle(fontSize: 16, height: 1.5),
                    onChecklistToggle: _toggleChecklist,
                  ),
                ],
              ),
            ),
            if (currentNote.imagePath != null) ...[
              const SizedBox(height: 16),
              _buildCard(
                context,
                title: 'Image',
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.file(
                    File(currentNote.imagePath!),
                    width: double.infinity,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                      height: 200,
                      color: Colors.grey.shade200,
                      alignment: Alignment.center,
                      child: const Icon(Icons.broken_image, size: 60),
                    ),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 16),
            _buildCard(
              context,
              title: 'Information',
              child: Column(
                children: [
                  _buildInfoRow(Icons.access_time, 'Created',
                      _formatDate(currentNote.createdAt)),
                  const SizedBox(height: 8),
                  _buildInfoRow(Icons.update, 'Updated',
                      _formatDate(currentNote.updatedAt)),
                  const SizedBox(height: 8),
                  _buildInfoRow(Icons.label, 'Label', currentNote.label),
                  const SizedBox(height: 8),
                  _buildInfoRow(
                    Icons.color_lens,
                    'Color',
                    currentNote.color,
                    trailing: Container(
                      width: 20,
                      height: 20,
                      decoration: BoxDecoration(
                        color: color,
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(color: Colors.grey.shade300),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCard(BuildContext context,
      {required String title, required Widget child}) {
    return Card(
      elevation: 4,
      shadowColor: Colors.blue.withOpacity(0.2),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title,
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            child,
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value,
      {Widget? trailing}) {
    return Row(
      children: [
        Icon(icon, color: Colors.blue, size: 18),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            '$label: $value',
            style: const TextStyle(fontSize: 14),
          ),
        ),
        if (trailing != null) trailing,
      ],
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year} '
        '${date.hour}:${date.minute.toString().padLeft(2, '0')}';
  }

  Color _getColorFromHex(String hexColor) {
    hexColor = hexColor.replaceAll("#", "");
    if (hexColor.length == 6) hexColor = "FF$hexColor";
    return Color(int.parse("0x$hexColor"));
  }

  void _showDeleteConfirmation() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete Notes'),
        content: const Text('Are you sure you want to delete this note?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              await _databaseHelper.deleteNote(currentNote.id!);
              if (mounted) Navigator.pop(context, 'deleted');
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.redAccent,
              foregroundColor: Colors.white,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }
}
