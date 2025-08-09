import 'dart:io';
import 'dart:convert';
import 'package:edu_app/app/database/databasehelper.dart';
import 'package:edu_app/features/auth/conrollers/auth_provider.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:edu_app/features/textbook/views/widgets/theme_provider.dart';

class AddBookScreen extends ConsumerStatefulWidget {
  const AddBookScreen({super.key});

  @override
  _AddBookScreenState createState() => _AddBookScreenState();
}

class _AddBookScreenState extends ConsumerState<AddBookScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _titleController = TextEditingController();
  File? _selectedImage;
  String? _selectedCategory;
  List<Map<String, dynamic>> categories = [];

  @override
  void initState() {
    super.initState();
    _fetchCategories();
  }

  Future<void> _fetchCategories() async {
    try {
      final response = await http.get(
        Uri.parse(
            'http://edu-app.us-east-2.elasticbeanstalk.com/api/categories'),
      );

      if (response.statusCode == 200) {
        List<dynamic> categoryList = jsonDecode(response.body);
        setState(() {
          categories = categoryList
              .map((category) => {
                    'id': category['id'],
                    'name': category['name'],
                  })
              .toList();
        });
      } else {
        throw Exception('Failed to load categories');
      }
    } catch (e) {
      print('Error fetching categories: $e');
    }
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: ImageSource.gallery);
    if (pickedFile != null) {
      setState(() {
        _selectedImage = File(pickedFile.path);
      });
    }
  }

  Future<void> _addBook() async {
  if (_formKey.currentState!.validate()) {
    if (_selectedCategory == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Please select a category')),
      );
      return;
    }

    print('Form is valid. Proceeding with the request...');

    // Save the book data in the local SQLite database first
    Map<String, dynamic> bookData = {
      'title': _titleController.text,
      'categoryId': _selectedCategory,
      'imagePath': _selectedImage?.path ?? '',
    };

    // Insert book into the local SQLite database
    await DatabaseHelper().insertBook(bookData);
    print('Book saved locally in SQLite');

    var request = http.MultipartRequest(
      'POST',
      Uri.parse('http://edu-app.us-east-2.elasticbeanstalk.com/api/books'),
    );


    print('Adding form data: title: ${_titleController.text}');
    request.fields['title'] = _titleController.text;


    print('Adding category ID: $_selectedCategory');
    request.fields['categories[0]'] = _selectedCategory!;


    if (_selectedImage != null) {
      print('Adding image: ${_selectedImage!.path}');
      request.files.add(await http.MultipartFile.fromPath(
        'cover_image',
        _selectedImage!.path,
      ));
    } else {
      print('No image selected.');
    }

    // Fetch the token from the auth provider
    final authState = ref.watch(authProvider);
    final token = authState?['token'];

    if (token == null) {
      print('Token is missing or expired.');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Token is missing or expired. Please log in again.')),
      );
      return;
    }
    print('Token retrieved: $token');

    // Add authorization header with Bearer token
    request.headers['Authorization'] = 'Bearer $token';

    // Send the request
    try {
      print('Sending request...');
      final response = await request.send();

      print('Response status code: ${response.statusCode}');
      if (response.statusCode == 201) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Book "${_titleController.text}" added successfully!'),
          ),
        );
      } else {
        print('Failed to add book. Response body: ${await response.stream.bytesToString()}');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to add book')),
        );
      }
    } catch (e) {
      print('Error occurred during request: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    }

    // Clear the form
    _titleController.clear();
    setState(() {
      _selectedImage = null;
      _selectedCategory = null;
    });
  }
}


  @override
  Widget build(BuildContext context) {
    final isDarkMode = ref.watch(themeProvider);
    Color textColor = isDarkMode ? Colors.white : Colors.black;
    Color backgroundColor = isDarkMode ? Colors.grey[900]! : Colors.white;
    Color fieldColor = isDarkMode ? Colors.grey[800]! : Colors.grey[100]!;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Add Book',
          style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Colors.indigoAccent),
        ),
        backgroundColor: isDarkMode ? Colors.grey[900] : Colors.white,
        elevation: 1,
        iconTheme:
            IconThemeData(color: isDarkMode ? Colors.white : Colors.black),
      ),
      body: Container(
        color: backgroundColor,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              Text(
                'Add a New Book',
                style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: textColor),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _titleController,
                decoration: InputDecoration(
                  labelText: 'Book Title',
                  filled: true,
                  fillColor: fieldColor,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                  labelStyle: TextStyle(
                      color: isDarkMode ? Colors.white : Colors.black),
                ),
                style: TextStyle(color: textColor),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter the book title';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              GestureDetector(
                onTap: _pickImage,
                child: Container(
                  height: 180,
                  decoration: BoxDecoration(
                    color: isDarkMode ? Colors.grey[700] : Colors.grey[200],
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                        color: isDarkMode ? Colors.grey : Colors.grey[400]!),
                  ),
                  child: _selectedImage != null
                      ? ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.file(
                            _selectedImage!,
                            fit: BoxFit.cover,
                          ),
                        )
                      : Center(
                          child: Text(
                            'Tap to select cover image',
                            style: TextStyle(
                                color: isDarkMode
                                    ? Colors.white60
                                    : Colors.grey[600]),
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 16),
              DropdownButton<String>(
                value: _selectedCategory,
                hint: Text(
                  'Select Category',
                  style: TextStyle(
                    color: isDarkMode ? Colors.white60 : Colors.grey[600], 
                  ),
                ),
                isExpanded: true,
                onChanged: (value) {
                  setState(() {
                    _selectedCategory = value;
                  });
                },
                items: categories.map((category) {
                  return DropdownMenuItem<String>(
                    value: category['id'].toString(), 
                    child: Text(
                      category['name'],
                      style: TextStyle(
                        color: isDarkMode ? Colors.white : Colors.black, 
                      ),
                    ),
                  );
                }).toList(),
                dropdownColor: isDarkMode ? Colors.grey[800] : Colors.white, 
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: _addBook,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.indigo,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Text('Add Book',
                    style: TextStyle(fontSize: 16, color: Colors.white)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
