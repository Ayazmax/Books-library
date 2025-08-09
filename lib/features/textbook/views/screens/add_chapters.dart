import 'dart:convert';
import 'package:edu_app/app/database/databasehelper.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:edu_app/features/auth/conrollers/auth_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:edu_app/features/textbook/views/widgets/theme_provider.dart';

class AddChaptersScreen extends ConsumerStatefulWidget {
  const AddChaptersScreen({super.key});

  @override
  ConsumerState<AddChaptersScreen> createState() => _AddChaptersScreenState();
}

class _AddChaptersScreenState extends ConsumerState<AddChaptersScreen> {
  List<Map<String, dynamic>> _books = [];
  List<Map<String, dynamic>> _chapters = []; 
  String? token;
  String? selectedBook;
  final TextEditingController _chapterTitleController = TextEditingController();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final authState = ref.watch(authProvider);
    token = authState?['token'];

    if (token != null) {
      _fetchBooks();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('User not authenticated')),
      );
    }
  }

  Future<void> _fetchBooks() async {
    if (token == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('User not authenticated')),
      );
      return;
    }

    try {
      final response = await http.get(
        Uri.parse('http://edu-app.us-east-2.elasticbeanstalk.com/api/books'),
        headers: {'Authorization': 'Bearer $token'},
      );

      if (response.statusCode == 200) {
        final Map<String, dynamic> data = json.decode(response.body);
        final List<dynamic> booksData = data['data'];

        setState(() {
          _books = List<Map<String, dynamic>>.from(booksData);
        });
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to fetch books')),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Error fetching books')),
      );
    }
  }

  Future<void> _fetchChapters() async {
    if (selectedBook == null) {
      return;
    }

    try {
      final response = await http.get(
        Uri.parse(
            'http://edu-app.us-east-2.elasticbeanstalk.com/api/books/$selectedBook/chapters'),
        headers: {'Authorization': 'Bearer $token'},
      );

      if (response.statusCode == 200) {
        final Map<String, dynamic> data = json.decode(response.body);
        final List<dynamic> chaptersData = data['data'];

        setState(() {
          _chapters = List<Map<String, dynamic>>.from(chaptersData);
        });
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to fetch chapters')),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Error fetching chapters')),
      );
    }
  }

  Future<void> _addChapter() async {
  if (token == null || selectedBook == null || _chapterTitleController.text.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Please fill in all fields')),
    );
    return;
  }

  try {
    // Step 1: Save chapter to remote API
    final response = await http.post(
      Uri.parse('http://edu-app.us-east-2.elasticbeanstalk.com/api/chapters'),
      headers: {'Authorization': 'Bearer $token'},
      body: {
        'book_id': selectedBook!,
        'title': _chapterTitleController.text,
      },
    );

    if (response.statusCode == 201) {
      final chapter = {
        'book_id': selectedBook!,
        'title': _chapterTitleController.text,
      };
      await DatabaseHelper().insertChapter(chapter);  

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Chapter added successfully!')),
      );
      _chapterTitleController.clear();
      _fetchChapters(); 
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to add chapter')),
      );
    }
  } catch (e) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Error adding chapter')),
    );
  }
}


  // Method to delete chapter
  Future<void> _deleteChapter(String chapterId) async {
    if (token == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('User not authenticated')),
      );
      return;
    }

    try {
      final response = await http.delete(
        Uri.parse(
            'http://edu-app.us-east-2.elasticbeanstalk.com/api/chapters/$chapterId'),
        headers: {'Authorization': 'Bearer $token'},
      );

      if (response.statusCode == 204) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Chapter deleted successfully!')),
        );
        _fetchChapters(); 
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to delete chapter')),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Error deleting chapter')),
      );
    }
  }

  Future<List<dynamic>> _fetchSections(Map<String, dynamic> chapter) async {
  final chapterId = chapter['id'];
  print('Fetching sections for chapter ID: $chapterId');

  try {
    final response = await http.get(
      Uri.parse('http://edu-app.us-east-2.elasticbeanstalk.com/api/chapters/$chapterId/sections'),
      headers: {'Authorization': 'Bearer $token'},
    );

    if (response.statusCode == 200) {
      final Map<String, dynamic> sectionData = json.decode(response.body);
      print('Sections fetched for chapter ID $chapterId: ${sectionData['data']}');
      return sectionData['data'];
    } else {
      print('Failed to fetch sections for chapter ID $chapterId. Status code: ${response.statusCode}');
      return [];
    }
  } catch (e) {
    print('Error fetching sections for chapter ID $chapterId: $e');
    return [];
  }
}

Future<void> _addSection(String chapterId, String title, String content) async {
  if (token == null || chapterId.isEmpty || title.isEmpty || content.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Please fill in all fields')),
    );
    return;
  }

  try {
    final response = await http.post(
      Uri.parse('http://edu-app.us-east-2.elasticbeanstalk.com/api/sections'),
      headers: {'Authorization': 'Bearer $token'},
      body: {
        'chapter_id': chapterId,
        'title': title,
        'content': content,
      },
    );

    if (response.statusCode == 201) {
      final section = {
        'chapter_id': chapterId,
        'title': title,
        'content': content,
      };
      await DatabaseHelper().insertSection(section);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Section added successfully!')),
      );

      // Automatically fetch updated sections
      setState(() {
        _fetchSections({'id': chapterId}); 
      });
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to add section')),
      );
    }
  } catch (e) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Error adding section')),
    );
  }
}


// Method to delete section
Future<void> _deleteSection(String sectionId) async {
  if (token == null) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('User not authenticated')),
    );
    return;
  }

  try {
    final response = await http.delete(
      Uri.parse(
          'http://edu-app.us-east-2.elasticbeanstalk.com/api/sections/$sectionId'),
      headers: {'Authorization': 'Bearer $token'},
    );

    if (response.statusCode == 204) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Section deleted successfully!')),
      );
      setState(() {
        _fetchSections({'id': sectionId});
      });
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to delete section')),
      );
    }
  } catch (e) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Error deleting section')),
    );
  }
}



  @override
  Widget build(BuildContext context) {
    final isDarkMode = ref.watch(themeProvider);
    Color textColor = isDarkMode ? Colors.white : Colors.black;
    Color backgroundColor = isDarkMode ? Colors.grey[900]! : Colors.white;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Add Chapter'),
        backgroundColor: isDarkMode ? Colors.grey[900] : Colors.white,
        elevation: 4,
        iconTheme: IconThemeData(color: isDarkMode ? Colors.white : Colors.black),
        actions: [
          IconButton(
            icon: Icon(Icons.refresh, color: isDarkMode ? Colors.white : Colors.black),
            onPressed: () {
              setState(() {
                _chapters.clear();
                _fetchChapters();
              });
            },
          ),
        ],
      ),
      body: Container(
        color: backgroundColor,
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Select Book:',
              style: TextStyle(color: textColor, fontSize: 16, fontWeight: FontWeight.w600),
            ),
            DropdownButton<String>(
              value: selectedBook,
              hint: Text(
                'Choose a book',
                style: TextStyle(
                  color: textColor.withOpacity(0.7),
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
              ),
              onChanged: (newValue) {
                setState(() {
                  selectedBook = newValue;
                  _chapters.clear();
                });
                _fetchChapters();
              },
              items: _books.map((book) {
                return DropdownMenuItem<String>(
                  value: book['id'].toString(),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12.0),
                    child: Text(
                      book['title'],
                      style: TextStyle(
                        color: textColor,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                );
              }).toList(),
              isExpanded: true,
                icon: Icon(
                  Icons.arrow_drop_down,
                  color: textColor,
                  size: 28,
                ),
                iconSize: 28,
                underline: Container(
                  height: 2,
                  color: isDarkMode ? Colors.grey[700]! : Colors.blueAccent,
                ),
                style: TextStyle(
                  color: textColor,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
                dropdownColor: isDarkMode ? Colors.grey[850] : Colors.white,
                elevation: 4,
              ),
            
            const SizedBox(height: 16),

            Text(
              'Chapter Title:',
              style: TextStyle(color: textColor, fontSize: 16, fontWeight: FontWeight.w600),
            ),
            TextField(
              controller: _chapterTitleController,
              decoration: InputDecoration(
                hintText: 'Enter chapter title',
                hintStyle: TextStyle(color: textColor.withOpacity(0.6)),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(color: textColor.withOpacity(0.3)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(color: Colors.blueAccent),
                ),
              ),
            ),
            const SizedBox(height: 16),

            Center(
              child: ElevatedButton(
                onPressed: _addChapter,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blueAccent,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(30),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 12),
                  elevation: 5,
                ),
                child: const Text('Add Chapter', style: TextStyle(fontWeight: FontWeight.w500, color: Colors.white)),
              ),
            ),
            const SizedBox(height: 32),

            if (_chapters.isNotEmpty) ...[
              Text(
                'Chapters:',
                style: TextStyle(color: textColor, fontSize: 16, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 10),
              Expanded(
                child: ListView.builder(
                  itemCount: _chapters.length,
                  itemBuilder: (context, index) {
                    final chapter = _chapters[index];
                    return Card(
                      elevation: 4,
                      margin: const EdgeInsets.symmetric(vertical: 8),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      child: ExpansionTile(
                        title: Text(
                          chapter['title'],
                          style: TextStyle(
                            color: textColor,
                            fontSize: 18,
                            fontWeight: FontWeight.bold, 
                          ),
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            // Add Section Icon
                            IconButton(
                              icon: Icon(Icons.add, color: Colors.green),
                              onPressed: () {
                                showDialog(
                                  context: context,
                                  builder: (context) {
                                    final titleController = TextEditingController();
                                    final contentController = TextEditingController();
                                    return AlertDialog(
                                      title: const Text('Add Section'),
                                      content: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          TextField(
                                            controller: titleController,
                                            decoration: const InputDecoration(labelText: 'Section Title'),
                                          ),
                                          TextField(
                                            controller: contentController,
                                            decoration: const InputDecoration(labelText: 'Section Content'),
                                          ),
                                        ],
                                      ),
                                      actions: [
                                        TextButton(
                                          onPressed: () {
                                            Navigator.pop(context);
                                          },
                                          child: const Text('Cancel'),
                                        ),
                                        TextButton(
                                          onPressed: () {
                                            _addSection(
                                              chapter['id'].toString(),
                                              titleController.text,
                                              contentController.text,
                                            );
                                            Navigator.pop(context);
                                          },
                                          child: const Text('Add'),
                                        ),
                                      ],
                                    );
                                  },
                                );
                              },
                            ),
                            IconButton(
                              icon: Icon(Icons.delete, color: Colors.red),
                              onPressed: () {
                                _deleteChapter(chapter['id'].toString());
                              },
                            ),
                          ],
                        ),
                        children: <Widget>[
                          FutureBuilder<List<dynamic>>(
                            future: _fetchSections(chapter),
                            builder: (context, snapshot) {
                              if (snapshot.connectionState == ConnectionState.waiting) {
                                return const Center(child: CircularProgressIndicator());
                              } else if (snapshot.hasError) {
                                return ListTile(
                                  title: Text('Error fetching sections', style: TextStyle(color: Colors.red)),
                                );
                              } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
                                return ListTile(
                                  title: Text('No sections available', style: TextStyle(color: textColor)),
                                );
                              } else {
                                final sections = snapshot.data!;
                                return ListView.builder(
                                  shrinkWrap: true,
                                  physics: const ClampingScrollPhysics(),
                                  itemCount: sections.length,
                                  itemBuilder: (context, sectionIndex) {
                                    final section = sections[sectionIndex];
                                    return Card(
                                      elevation: 3,
                                      margin: const EdgeInsets.symmetric(vertical: 8),
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                      child: ExpansionTile(
                                        title: Text(
                                          section['title'],
                                          style: TextStyle(color: textColor),
                                        ),
                                        trailing: IconButton(
                                          icon: Icon(Icons.delete, color: Colors.red),
                                          onPressed: () {
                                            _deleteSection(section['id'].toString());
                                          },
                                        ),
                                        children: [
                                          Padding(
                                            padding: const EdgeInsets.all(8.0),
                                            child: Text(
                                              section['content'],
                                              style: TextStyle(color: textColor),
                                            ),
                                          ),
                                        ],
                                      ),
                                    );
                                  },
                                );
                              }
                            },
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
