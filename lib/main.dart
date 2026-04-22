import 'dart:io';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';

void main() {
  runApp(MyApp());
}

class MyApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: "Interior App",
      theme: ThemeData(
        primarySwatch: Colors.deepPurple,
      ),
      home: HomePage(),
    );
  }
}

class HomePage extends StatefulWidget {
  @override
  _HomePageState createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  File? image;
  List furniture = [];
  String result = "";
  bool loading = false;

  TextEditingController budgetController = TextEditingController();

  Future pickImage() async {
    final picked = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (picked != null) {
      setState(() => image = File(picked.path));
    }
  }

  // 🔥 UPDATED FUNCTION
  Future uploadImage() async {
    if (image == null || budgetController.text.isEmpty) {
      setState(() {
        result = "Please select image and enter budget";
      });
      return;
    }

    int budget = int.tryParse(budgetController.text) ?? 0;

    // ✅ NEW VALIDATION
    if (budget < 30000) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Minimum budget is ₹30000")),
      );
      return;
    }

    setState(() {
      loading = true;
      result = "";
      furniture = [];
    });

    try {
      var request = http.MultipartRequest(
        'POST',
        Uri.parse("http://10.0.2.2:8000/upload"),
      );

      request.fields['budget'] = budget.toString();

      request.files.add(
        await http.MultipartFile.fromPath('image', image!.path),
      );

      var response = await request.send();
      var res = await http.Response.fromStream(response);

      if (res.statusCode == 200) {
        var data = json.decode(res.body);

        setState(() {
          loading = false;

          result = """
Room Type: ${data['room_type']}
Room Size: ${data['room_size']}

Suggestions:
${data['suggestions'].join("\n")}

Budget Range:
${data['estimated_cost']}
""";

          furniture = data['furniture'];
        });
      } else {
        setState(() {
          loading = false;
          result = "Error: ${res.statusCode}";
        });
      }
    } catch (e) {
      setState(() {
        loading = false;
        result = "Connection Error: $e";
      });
    }
  }

  Future openLink(String url) async {
    await launchUrl(Uri.parse(url));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("Interior Designer"),
        centerTitle: true,
      ),
      body: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          children: [
            // 🔥 STYLED TEXTFIELD
            TextField(
              controller: budgetController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: "Enter Budget (Min ₹30000)",
                prefixIcon: Icon(Icons.currency_rupee),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),

            SizedBox(height: 15),

            // IMAGE PREVIEW
            image != null
                ? ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.file(image!, height: 180),
                  )
                : Text("No image selected"),

            SizedBox(height: 15),

            // BUTTON 1
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                padding: EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                backgroundColor: Colors.deepPurple,
              ),
              onPressed: pickImage,
              icon: Icon(Icons.image),
              label: Text("Select Room Image"),
            ),

            SizedBox(height: 10),

            // BUTTON 2
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                padding: EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                backgroundColor: Colors.green,
              ),
              onPressed: uploadImage,
              icon: Icon(Icons.auto_fix_high),
              label: Text("Generate Design"),
            ),

            SizedBox(height: 10),

            loading
                ? CircularProgressIndicator()
                : Expanded(
                    child: ListView(
                      children: [
                        Text(
                          result,
                          style: TextStyle(fontSize: 15),
                        ),
                        SizedBox(height: 20),

                        Text(
                          "Furniture Links",
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),

                        ...furniture.map((item) => Card(
                              elevation: 4,
                              margin: EdgeInsets.symmetric(vertical: 6),
                              child: ListTile(
                                title: Text(item['name']),
                                trailing: Icon(Icons.open_in_new),
                                onTap: () => openLink(item['link']),
                              ),
                            ))
                      ],
                    ),
                  )
          ],
        ),
      ),
    );
  }
}