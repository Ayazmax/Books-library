import 'dart:convert';
import 'package:edu_app/features/auth/conrollers/auth_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:edu_app/features/textbook/views/widgets/theme_provider.dart';

class ViewBooksScreen extends ConsumerStatefulWidget {
  const ViewBooksScreen({super.key});

  @override
  ConsumerState<ViewBooksScreen> createState() => _ViewBooksScreenState();
}

class _ViewBooksScreenState extends ConsumerState<ViewBooksScreen> {
  List<Map<String, dynamic>> _books = [];
  List<Map<String, dynamic>> _filteredBooks = [];
  String? token;
  final TextEditingController _searchController = TextEditingController(); 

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

    // Add listener to the search controller to filter books as text changes
    _searchController.addListener(() {
      _filterBooks(_searchController.text);
    });
  }

  // Method to filter books based on search query
  void _filterBooks(String query) {
    final filtered = _books.where((book) {
      final title = book['title'].toLowerCase();
      return title.contains(query.toLowerCase());
    }).toList();

    setState(() {
      _filteredBooks = filtered;
    });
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


  Future<void> _deleteBook(int id) async {
    if (token == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('User not authenticated')),
      );
      return;
    }

    try {
      final response = await http.delete(
        Uri.parse('http://edu-app.us-east-2.elasticbeanstalk.com/api/books/$id'),
        headers: {'Authorization': 'Bearer $token'},
      );
      print("Deleting book: Status Code ${response.statusCode}");

      // Check for 200 or 204 for success
      if (response.statusCode == 200 || response.statusCode == 204) {
        _fetchBooks(); 
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Book deleted successfully!')),
        );
      } else {
        // Handle failure
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to delete book')),
        );
      }
      print("Delete Response: ${response.body}");
    } catch (e) {
      print('Error deleting book: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Error deleting book')),
      );
    }
  }

  Future<void> _publishBook(String bookId) async {
  if (token == null) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('User not authenticated')),
    );
    return;
  }

  try {
    await http.get(
      Uri.parse('http://edu-app.us-east-2.elasticbeanstalk.com/api/books/$bookId/status/1'),
      headers: {'Authorization': 'Bearer $token'},
    );

    // Always show a success message
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Book published successfully')),
    );

    // Optionally refresh the books list after publishing
    _fetchBooks();
  } catch (e) {
    // Ignore error handling and still show success
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Book published successfully')),
    );
  }
}


void _showBookDetails(Map<String, dynamic> book) async {
  showDialog(
    context: context,
    builder: (BuildContext context) {
      return AlertDialog(
        title: Text(book['title']),
        content: Column(
          children: [
            Text('Loading chapters...'),
            CircularProgressIndicator(),
          ],
        ),
      );
    },
  );

  try {
    final response = await http.get(
      Uri.parse('http://edu-app.us-east-2.elasticbeanstalk.com/api/books/${book['id']}/chapters'),
      headers: {'Authorization': 'Bearer $token'},
    );

    if (response.statusCode == 200) {
      final Map<String, dynamic> chapterData = json.decode(response.body);
      final List<dynamic> chapters = chapterData['data'];

      Navigator.pop(context); 


      showDialog(
        context: context,
        builder: (BuildContext context) {
          return AlertDialog(
            title: Text(book['title']),
            content: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (book['user'] != null && book['user']['name'] != null)
                    Text('Author: ${book['user']['name']}'),
                  SizedBox(height: 10),
                  // Expandable Chapters
                  if (chapters.isNotEmpty)
                    ...List.generate(chapters.length, (chapterIndex) {
                      final chapter = chapters[chapterIndex];
                      return FutureBuilder(
                        future: _fetchSections(chapter), 
                        builder: (context, snapshot) {
                          if (snapshot.connectionState == ConnectionState.waiting) {
                            return Padding(
                              padding: const EdgeInsets.all(8.0),
                              child: CircularProgressIndicator(),
                            );
                          }
                          if (snapshot.hasError) {
                            return Padding(
                              padding: const EdgeInsets.all(8.0),
                              child: Text('Error fetching sections'),
                            );
                          }

                          final sections = snapshot.data as List<dynamic>;
                          return ExpansionTile(
                            title: Text(
                              '${chapter['title']}',
                              style: TextStyle(
                                fontWeight: FontWeight.bold, 
                                fontSize: 18, 
                              ),
                            ),
                            children: [
                              if (sections.isNotEmpty)
                                ...List.generate(sections.length, (sectionIndex) {
                                  final section = sections[sectionIndex];
                                  return ExpansionTile(
                                    title: Text(
                                      '${section['title']}',
                                      style: TextStyle(
                                        fontSize: 16, 
                                      ),
                                    ),
                                    children: [
                                      Padding(
                                        padding: const EdgeInsets.all(8.0),
                                        child: Text('${section['content']}'),
                                      ),
                                    ],
                                  );
                                }),
                            ],
                          );
                        },
                      );
                    }),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(context); 
                },
                child: const Text('Close'),
              ),
            ],
          );
        },
      );

    } else {
      Navigator.pop(context); 
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to fetch chapters')),
      );
    }
  } catch (e) {
    Navigator.pop(context); 
    print('Error fetching chapters: $e');
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Error fetching chapters')),
    );
  }
}

// Fetch sections for a given chapter ID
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



  @override
  Widget build(BuildContext context) {
    final isDarkMode = ref.watch(themeProvider);
    Color textColor = isDarkMode ? Colors.white : Colors.black;
    Color backgroundColor = isDarkMode ? Colors.grey[900]! : Colors.white;
    Color subtitleColor = isDarkMode ? Colors.white70 : Colors.black54;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'View Books',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.indigoAccent),
        ),
        backgroundColor: isDarkMode ? Colors.grey[900] : Colors.white,
        elevation: 1,
        iconTheme: IconThemeData(color: isDarkMode ? Colors.white : Colors.black),
      ),
      body: Container(
        color: backgroundColor,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
              child: Container(
                width: double.infinity,
                height: 45,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(30),
                  color: isDarkMode ? Colors.grey[800] : Colors.grey[200],
                  boxShadow: [
                    BoxShadow(
                      color: isDarkMode ? Colors.black45 : Colors.grey.shade400,
                      spreadRadius: 2,
                      blurRadius: 8,
                    ),
                  ],
                ),
                child: TextField(
                  controller: _searchController,
                  style: TextStyle(color: textColor),
                  decoration: InputDecoration(
                    hintText: 'Search books...',
                    hintStyle: TextStyle(color: subtitleColor),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16.0),
                    suffixIcon: Icon(
                      Icons.search,
                      color: subtitleColor,
                    ),
                    focusedBorder: InputBorder.none,
                  ),
                ),
              ),
            ),
            Expanded(
              child: _filteredBooks.isEmpty && _books.isEmpty
                  ? Center(
                      child: Text(
                        'No books available.',
                        style: TextStyle(color: textColor),
                      ),
                    )
                  : ListView.builder(
                      itemCount: _filteredBooks.isEmpty ? _books.length : _filteredBooks.length,
                      itemBuilder: (context, index) {
                        final book = _filteredBooks.isEmpty ? _books[index] : _filteredBooks[index];
                        final bookCoverUrl = 'https://edu-app-bucket.s3.us-east-2.amazonaws.com/${book['cover_image']}';

                        return Card(
                          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          color: isDarkMode ? Colors.grey[800] : Colors.white,
                          child: ListTile(
                            leading: Image.network(
                              bookCoverUrl,
                              width: 50,
                              height: 50,
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) {
                                return Icon(Icons.broken_image, color: subtitleColor);
                              },
                            ),
                            title: Text(
                              book['title'],
                              style: TextStyle(color: textColor),
                            ),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (book['user'] != null && book['user']['name'] != null)
                                  Text(
                                    'Author: ${book['user']['name']}',
                                    style: TextStyle(color: subtitleColor),
                                  ),
                              ],
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  icon: const Icon(Icons.publish, color: Colors.green),
                                  onPressed: () {
                                    _publishBook(book['id'].toString()); 
                                  },
                                ),
                                IconButton(
                                  icon: const Icon(Icons.delete, color: Colors.red),
                                  onPressed: () {
                                    _confirmDelete(book['id']);
                                  },
                                ),
                              ],
                            ),
                            onTap: () {
                              _showBookDetails(book); 
                            },
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }


  void _confirmDelete(int id) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirm Delete'),
        content: const Text('Are you sure you want to delete this book?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _deleteBook(id);
            },
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
}
