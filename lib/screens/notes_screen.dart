import 'package:flutter/material.dart';
import 'dart:async';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import '../models/note.dart';
import '../services/note_service.dart';
import '../services/premium_service.dart';
import 'pdf_viewer_screen.dart';

class NotesScreen extends StatefulWidget {
  const NotesScreen({super.key});

  @override
  State<NotesScreen> createState() => _NotesScreenState();
}

class _NotesScreenState extends State<NotesScreen>
    with TickerProviderStateMixin {
  final NoteService _noteService = NoteService();
  final PremiumService _premiumService = PremiumService();
  List<Note> _textNotes = [];
  List<Note> _pdfNotes = [];
  StreamSubscription<List<Note>>? _notesSubscription;
  late TabController _tabController;
  String _searchQuery = '';
  String _selectedCategory = 'All';

  final List<String> _categories = [
    'All',
    'Study',
    'Personal',
    'Work',
    'Other'
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() {
      setState(() {});
    });
    _initializeNotes();
  }

  @override
  void dispose() {
    _notesSubscription?.cancel();
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _initializeNotes() async {
    _notesSubscription = _noteService.notesStream().listen((notes) {
      if (mounted) {
        setState(() {
          _textNotes = notes.where((note) => note.pdfPath == null).toList();
          _pdfNotes = notes.where((note) => note.pdfPath != null).toList();
        });
      }
    });
  }

  List<Note> _getFilteredNotes(List<Note> notes) {
    return notes.where((note) {
      final matchesSearch =
          note.title.toLowerCase().contains(_searchQuery.toLowerCase()) ||
              note.content.toLowerCase().contains(_searchQuery.toLowerCase());
      final matchesCategory =
          _selectedCategory == 'All' || note.category == _selectedCategory;
      return matchesSearch && matchesCategory;
    }).toList();
  }

  Future<void> _addNote(String title, String content) async {
    final note = Note(
      id: '', // Will be set by the service
      title: title,
      content: content,
    );
    await _noteService.addNote(note);
  }

  Future<void> _deleteNote(Note note) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Note'),
        content: const Text('Are you sure you want to delete this note?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await _noteService.deleteNote(note);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Note deleted')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notes'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Text Notes'),
            Tab(text: 'PDF Notes'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildNotesTab(_textNotes, isPdfTab: false),
          _buildNotesTab(_pdfNotes, isPdfTab: true),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _tabController.index == 0
            ? () => _showAddOrEditNoteDialog(context)
            : () => _pickAndUploadPdf(),
        child: Icon(_tabController.index == 0 ? Icons.add : Icons.upload_file),
      ),
    );
  }

  Widget _buildNotesTab(List<Note> notes, {required bool isPdfTab}) {
    final filteredNotes = _getFilteredNotes(notes);

    return Column(
      children: [
        if (isPdfTab) ...[
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Container(
              padding: const EdgeInsets.all(12.0),
              decoration: BoxDecoration(
                color: Colors.blue.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8.0),
              ),
              child: const Text(
                'Up to 100MB PDFs are free. PDFs over 100MB require premium. Up to 20 PDFs are free, more require premium.',
                style: TextStyle(fontSize: 14, color: Colors.blue),
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ],
        Padding(
          padding: const EdgeInsets.all(8.0),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  decoration: const InputDecoration(
                    hintText: 'Search notes...',
                    prefixIcon: Icon(Icons.search),
                    border: OutlineInputBorder(),
                  ),
                  onChanged: (value) => setState(() => _searchQuery = value),
                ),
              ),
              const SizedBox(width: 8),
              DropdownButton<String>(
                value: _selectedCategory,
                items: _categories.map((category) {
                  return DropdownMenuItem(
                    value: category,
                    child: Text(category),
                  );
                }).toList(),
                onChanged: (value) =>
                    setState(() => _selectedCategory = value!),
              ),
            ],
          ),
        ),
        Expanded(
          child: filteredNotes.isEmpty
              ? Center(
                  child: Text(
                      isPdfTab ? 'No PDF notes yet.' : 'No text notes yet.'),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(8),
                  itemCount: filteredNotes.length,
                  itemBuilder: (context, index) {
                    final note = filteredNotes[index];
                    return Card(
                      margin: const EdgeInsets.symmetric(vertical: 8.0),
                      child: ListTile(
                        leading: IconButton(
                          icon: Icon(
                            note.isFavorite
                                ? Icons.favorite
                                : Icons.favorite_border,
                            color: note.isFavorite ? Colors.red : Colors.grey,
                          ),
                          onPressed: () {
                            note.isFavorite = !note.isFavorite;
                            _noteService.updateNote(note);
                            setState(() {});
                          },
                        ),
                        title: Text(note.title),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              note.content,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            if (note.category != null) ...[
                              const SizedBox(height: 4),
                              Chip(
                                label: Text(note.category!),
                                backgroundColor: Colors.blue.withOpacity(0.2),
                                padding: EdgeInsets.zero,
                                materialTapTargetSize:
                                    MaterialTapTargetSize.shrinkWrap,
                              ),
                            ],
                          ],
                        ),
                        trailing: PopupMenuButton(
                          itemBuilder: (context) => [
                            PopupMenuItem(
                              child: const Text('Edit'),
                              onTap: () => _showAddOrEditNoteDialog(context,
                                  note: note, isPdfNote: isPdfTab),
                            ),
                            PopupMenuItem(
                              child: const Text('View Details'),
                              onTap: () => _showNoteDetails(context, note),
                            ),
                            PopupMenuItem(
                              child: const Text('Delete'),
                              onTap: () => _deleteNote(note),
                            ),
                          ],
                        ),
                        onTap: () => _showNoteDetails(context, note),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Future<void> _showAddOrEditNoteDialog(BuildContext context,
      {Note? note, bool isPdfNote = false}) async {
    final isEditing = note != null;
    final titleController =
        TextEditingController(text: isEditing ? note.title : '');
    final contentController =
        TextEditingController(text: isEditing ? note.content : '');
    String selectedCategory = isEditing ? (note.category ?? 'Study') : 'Study';

    await showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) => AlertDialog(
            title: Text(isEditing ? 'Edit Note' : 'Add Note'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                      controller: titleController,
                      decoration: const InputDecoration(labelText: 'Title')),
                  const SizedBox(height: 16),
                  TextField(
                      controller: contentController,
                      decoration: InputDecoration(
                          labelText: isPdfNote ? 'Description' : 'Content'),
                      maxLines: isPdfNote ? 3 : 5),
                  if (isPdfNote) ...[
                    const SizedBox(height: 16),
                    DropdownButtonFormField<String>(
                      initialValue: selectedCategory,
                      items: _categories
                          .where((cat) => cat != 'All')
                          .map((category) {
                        return DropdownMenuItem(
                          value: category,
                          child: Text(category),
                        );
                      }).toList(),
                      decoration: const InputDecoration(labelText: 'Category'),
                      onChanged: (value) =>
                          setState(() => selectedCategory = value!),
                    ),
                  ],
                ],
              ),
            ),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel')),
              TextButton(
                onPressed: () {
                  if (titleController.text.isNotEmpty &&
                      contentController.text.isNotEmpty) {
                    if (isEditing) {
                      note.title = titleController.text;
                      note.content = contentController.text;
                      if (isPdfNote) {
                        note.category = selectedCategory;
                      }
                      note.updatedAt = DateTime.now();
                      _noteService.updateNote(note);
                    } else {
                      _addNote(titleController.text, contentController.text);
                    }
                    Navigator.pop(context);
                  }
                },
                child: Text(isEditing ? 'Save' : 'Add'),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showNoteDetails(BuildContext context, Note note) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(note.title),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(note.content),
                const SizedBox(height: 16),
                if (note.category != null)
                  Chip(
                    label: Text(note.category!),
                    backgroundColor: Colors.blue.withOpacity(0.2),
                  ),
                const SizedBox(height: 8),
                Text('Created: ${note.createdAt.toString()}'),
                Text('Last updated: ${note.updatedAt.toString()}'),
                if (note.pdfPath != null) ...[
                  const SizedBox(height: 12),
                  ElevatedButton.icon(
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) =>
                            PdfViewerScreen(pdfUrl: note.pdfPath!),
                      ),
                    ),
                    icon: const Icon(Icons.picture_as_pdf),
                    label: const Text('View PDF'),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Close')),
          ],
        );
      },
    );
  }

  Future<void> _pickAndUploadPdf() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf'],
    );

    if (result != null && result.files.single.path != null) {
      final file = File(result.files.single.path!);
      final fileSize = await file.length();

      final canUpload = await _noteService.canUploadPdf(fileSize);
      if (!canUpload) {
        final isPremium = await _premiumService.isUserPremium();
        final pdfCount = await _noteService.getPdfCount();
        String message = 'Upload limit reached. ';
        if (!isPremium) {
          if (pdfCount >= 20) {
            message +=
                'You can upload up to 20 PDFs. Upgrade to premium for unlimited uploads.';
          } else if (fileSize > 100 * 1024 * 1024) {
            message +=
                'PDF size must be under 100MB. Upgrade to premium for larger files.';
          }
        }
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(message)),
        );
        return;
      }

      // Show dialog to enter title, description, and category
      final titleController = TextEditingController();
      final descriptionController = TextEditingController();
      String selectedCategory = 'Study';

      await showDialog(
        context: context,
        builder: (context) {
          return AlertDialog(
            title: const Text('Upload PDF'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: titleController,
                  decoration: const InputDecoration(labelText: 'Title'),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: descriptionController,
                  decoration: const InputDecoration(labelText: 'Description'),
                  maxLines: 3,
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: selectedCategory,
                  items:
                      _categories.where((cat) => cat != 'All').map((category) {
                    return DropdownMenuItem(
                      value: category,
                      child: Text(category),
                    );
                  }).toList(),
                  decoration: const InputDecoration(labelText: 'Category'),
                  onChanged: (value) => selectedCategory = value!,
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed: () async {
                  if (titleController.text.isNotEmpty &&
                      descriptionController.text.isNotEmpty) {
                    final note = Note(
                      id: '',
                      title: titleController.text,
                      content: descriptionController.text,
                      category: selectedCategory,
                      pdfPath: file.path,
                      fileSize: fileSize,
                    );
                    await _noteService.addNote(note);
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                          content: Text('PDF uploaded successfully')),
                    );
                  }
                },
                child: const Text('Upload'),
              ),
            ],
          );
        },
      );
    }
  }
}
