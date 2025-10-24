import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../models/note.dart';
import '../database/database_helper.dart';
import '../utils/text_formatter.dart';

class AddEditNoteScreen extends StatefulWidget {
  final Note? note;

  const AddEditNoteScreen({super.key, this.note});

  @override
  State<AddEditNoteScreen> createState() => _AddEditNoteScreenState();
}

class _AddEditNoteScreenState extends State<AddEditNoteScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final DatabaseHelper _dbHelper = DatabaseHelper(); // ✅ database instance

  String _selectedLabel = 'General';
  String _selectedColor = '#2196F3';
  String? _imagePath;
  String _previousText = '';

  final List<String> _labels = [
    'General',
    'Work',
    'Personal',
    'Shopping',
    'Health',
  ];

  final Map<String, Color> _colors = {
    '#2196F3': Colors.blue,
    '#4CAF50': Colors.green,
    '#FF9800': Colors.orange,
    '#F44336': Colors.red,
    '#9C27B0': Colors.purple,
  };

  @override
  void initState() {
    super.initState();
    if (widget.note != null) {
      _titleController.text = widget.note!.title;
      _descriptionController.text = widget.note!.description;
      _selectedLabel = widget.note!.label;
      _selectedColor = widget.note!.color;
      _imagePath = widget.note!.imagePath;
    }
    _previousText = _descriptionController.text;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    try {
      final picker = ImagePicker();
      final pickedFile = await picker.pickImage(source: ImageSource.gallery);
      if (pickedFile != null) {
        setState(() => _imagePath = pickedFile.path);
      }
    } catch (e) {
      _showError('Failed to select image');
    }
  }

  void _removeImage() => setState(() => _imagePath = null);

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.redAccent),
    );
  }

  /// ✅ Fungsi simpan/update ke database langsung
  Future<void> _saveNote() async {
    if (_formKey.currentState!.validate()) {
      final note = Note(
        id: widget.note?.id,
        title: _titleController.text.trim(),
        description: _descriptionController.text.trim(),
        label: _selectedLabel,
        color: _selectedColor,
        imagePath: _imagePath,
        createdAt: widget.note?.createdAt ?? DateTime.now(),
        updatedAt: DateTime.now(),
      );

      try {
        if (widget.note == null) {
          // INSERT BARU
          await _dbHelper.insertNote(note);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('✅ Catatan berhasil disimpan!')),
          );
        } else {
          // UPDATE DATA
          await _dbHelper.updateNote(note);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('✏️ Catatan berhasil diperbarui!')),
          );
        }

        Navigator.pop(context, true); // kembali dan refresh HomeScreen
      } catch (e) {
        _showError('Gagal menyimpan catatan: $e');
      }
    }
  }

  // === Tombol Format ===
  Widget _buildFormatButton(IconData icon, String tooltip, VoidCallback onTap) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: Colors.blue.withOpacity(0.05),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, size: 20, color: Colors.blue.shade600),
        ),
      ),
    );
  }

  // === Deteksi Enter (Checklist / List Handling)
  void _handleTextChange(String newValue) {
    if (newValue.length > _previousText.length &&
        newValue.contains('\n') &&
        newValue.endsWith('\n')) {
      final cursor = _descriptionController.selection.baseOffset;
      final result = TextFormatter.handleEnterPress(newValue, cursor);
      if (result['shouldUpdate'] == true) {
        _descriptionController.text = result['newText'];
        _descriptionController.selection = TextSelection.fromPosition(
          TextPosition(offset: result['newCursorPosition']),
        );
        _previousText = result['newText'];
        return;
      }
    }
    _previousText = newValue;
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.note != null;

    return Scaffold(
      backgroundColor: const Color(0xFFF7F9FB),
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.blue,
        title: Text(
          isEditing ? 'Edit Notes' : 'Add Notes',
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            onPressed: _saveNote,
            icon: const Icon(Icons.save_rounded, color: Colors.white),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              Card(
                elevation: 6,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                shadowColor: Colors.black26,
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      // 🔹 Judul
                      TextFormField(
                        controller: _titleController,
                        decoration: InputDecoration(
                          labelText: 'Note Title',
                          prefixIcon: const Icon(Icons.title_rounded),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        validator: (v) => v == null || v.trim().isEmpty
                            ? 'The title cannot be blank.'
                            : null,
                      ),
                      const SizedBox(height: 20),

                      // 🔹 Toolbar Format
                      Container(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade100,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            _buildFormatButton(Icons.check_box_outline_blank,
                                'Checklist', () {}),
                            _buildFormatButton(Icons.check_box,
                                'Checklist Completed', () {}),
                            _buildFormatButton(Icons.format_list_numbered,
                                'Numbered List', () {}),
                            _buildFormatButton(
                                Icons.toggle_on_rounded, 'Toggle', () {}),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // 🔹 Deskripsi
                      TextFormField(
                        controller: _descriptionController,
                        maxLines: 8,
                        onChanged: _handleTextChange,
                        decoration: InputDecoration(
                          labelText: 'Description Notes',
                          prefixIcon: const Icon(Icons.notes_rounded),
                          alignLabelWithHint: true,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        validator: (v) => v == null || v.trim().isEmpty
                            ? 'Deskripsi tidak boleh kosong'
                            : null,
                      ),
                      const SizedBox(height: 20),

                      // 🔹 Label & Warna
                      Row(
                        children: [
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              value: _selectedLabel,
                              decoration: InputDecoration(
                                labelText: 'Label',
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              items: _labels
                                  .map((label) => DropdownMenuItem(
                                        value: label,
                                        child: Text(label),
                                      ))
                                  .toList(),
                              onChanged: (v) =>
                                  setState(() => _selectedLabel = v!),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              value: _selectedColor,
                              decoration: InputDecoration(
                                labelText: 'Color',
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              items: _colors.entries
                                  .map(
                                    (e) => DropdownMenuItem(
                                      value: e.key,
                                      child: Row(
                                        children: [
                                          Container(
                                            width: 18,
                                            height: 18,
                                            decoration: BoxDecoration(
                                              color: e.value,
                                              shape: BoxShape.circle,
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Text(e.key),
                                        ],
                                      ),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (v) =>
                                  setState(() => _selectedColor = v!),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),

                      // 🔹 Gambar
                      Card(
                        elevation: 0,
                        color: Colors.grey.shade50,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Image',
                                style: TextStyle(fontWeight: FontWeight.bold),
                              ),
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  ElevatedButton.icon(
                                    onPressed: _pickImage,
                                    icon: const Icon(
                                        Icons.photo_library_rounded),
                                    label:
                                        const Text('Select from Gallery'),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Colors.blue,
                                      foregroundColor: Colors.white,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  if (_imagePath != null)
                                    Expanded(
                                      child: Text(
                                        _imagePath!.split('/').last,
                                        style: const TextStyle(
                                          fontSize: 13,
                                          color: Colors.grey,
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                ],
                              ),
                              if (_imagePath != null)
                                Align(
                                  alignment: Alignment.centerRight,
                                  child: TextButton.icon(
                                    onPressed: _removeImage,
                                    icon: const Icon(
                                        Icons.delete_outline_rounded,
                                        color: Colors.red),
                                    label: const Text(
                                      'Delete Image',
                                      style: TextStyle(color: Colors.red),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 30),

                      // 🔹 Tombol Simpan
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: _saveNote,
                          icon: const Icon(Icons.save_rounded),
                          label: Text(
                            isEditing ? 'UPDATE NOTE' : 'SAVE NOTE',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.blue,
                            foregroundColor: Colors.white,
                            padding:
                                const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
