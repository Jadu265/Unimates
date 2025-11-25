import 'package:flutter/material.dart';
import 'package:pdfx/pdfx.dart';

class PdfViewerScreen extends StatefulWidget {
  final String pdfUrl;

  const PdfViewerScreen({super.key, required this.pdfUrl});

  @override
  State<PdfViewerScreen> createState() => _PdfViewerScreenState();
}

class _PdfViewerScreenState extends State<PdfViewerScreen> {
  late PdfController _pdfController;
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _initializePdf();
  }

  Future<void> _initializePdf() async {
    try {
      _pdfController = PdfController(
        document: PdfDocument.openFile(widget.pdfUrl),
      );
      setState(() {
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
        _errorMessage = 'Failed to load PDF: $e';
      });
    }
  }

  @override
  void dispose() {
    _pdfController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('PDF Viewer'),
        actions: [
          IconButton(
            icon: const Icon(Icons.share),
            onPressed: () {
              // Share functionality can be added here
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                    content: Text('Share functionality coming soon')),
              );
            },
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _errorMessage != null
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.error, size: 64, color: Colors.red),
                      const SizedBox(height: 16),
                      Text(_errorMessage!, textAlign: TextAlign.center),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: _initializePdf,
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                )
              : PdfView(
                  controller: _pdfController,
                  scrollDirection: Axis.vertical,
                  pageSnapping: false,
                  physics: const BouncingScrollPhysics(),
                  renderer: (PdfPage page) => page.render(
                    width: page.width * 2,
                    height: page.height * 2,
                    format: PdfPageImageFormat.jpeg,
                    backgroundColor: '#FFFFFF',
                  ),
                  onDocumentLoaded: (document) {
                    // PDF loaded successfully
                  },
                  onPageChanged: (page) {
                    // Page changed
                  },
                  onDocumentError: (error) {
                    setState(() {
                      _errorMessage = 'Document error: $error';
                    });
                  },
                ),
    );
  }
}
