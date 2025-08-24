import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

void main() {
  runApp(MonApplication());
}

class MonApplication extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Application Météo',
      theme: ThemeData(primarySwatch: Colors.blue),
      home: PrevisionInterface(),
    );
  }
}

class PrevisionInterface extends StatefulWidget {
  @override
  _PrevisionInterfaceState createState() => _PrevisionInterfaceState();
}

class _PrevisionInterfaceState extends State<PrevisionInterface> {
  final TextEditingController _controller = TextEditingController();
  bool _isLoading = false;
  Map<String, dynamic>? _donneesMeteo;
  List<dynamic>? _donneesPrevisions;

  // 🎨 Choisir le dégradé selon la météo
  List<Color> _getBackgroundColors() {
    if (_donneesMeteo == null) {
      return [Colors.lightBlueAccent, Colors.blue.shade900]; // défaut
    }

    final description =
        _donneesMeteo!["weather"][0]["main"].toString().toLowerCase();

    if (description.contains("cloud")) {
      return [Colors.grey.shade400, Colors.blueGrey.shade700]; // nuageux
    } else if (description.contains("rain")) {
      return [Colors.indigo.shade700, Colors.black87]; // pluie
    } else if (description.contains("clear")) {
      return [Colors.lightBlueAccent, Colors.blue.shade700]; // ciel dégagé
    } else if (description.contains("snow")) {
      return [Colors.white, Colors.blueGrey.shade400]; // neige
    } else {
      return [Colors.orangeAccent, Colors.deepOrange]; // autres
    }
  }

  Future<void> _recupererDonnees() async {
    if (_controller.text.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Veuillez entrer une ville")));
      return;
    }

    setState(() {
      _isLoading = true;
      _donneesMeteo = null;
      _donneesPrevisions = null;
    });

    final ville = _controller.text;
    final apiKey =
        "516c92972eeb021547bfce66c1a7593b"; // 🔑 Remplacer ou sécuriser avec flutter_dotenv

    final urlMeteo = Uri.parse(
      "https://api.openweathermap.org/data/2.5/weather?q=$ville,SN&appid=$apiKey&units=metric&lang=fr",
    );
    final urlPrevisions = Uri.parse(
      "https://api.openweathermap.org/data/2.5/forecast?q=$ville,SN&appid=$apiKey&units=metric&lang=fr",
    );

    try {
      final reponseMeteo = await http.get(urlMeteo);
      final reponsePrev = await http.get(urlPrevisions);

      if (reponseMeteo.statusCode == 200 && reponsePrev.statusCode == 200) {
        final dataMeteo = json.decode(reponseMeteo.body);
        final dataPrev = json.decode(reponsePrev.body);

        // On garde une prévision par jour (12h)
        final previsions =
            dataPrev["list"]
                .where((item) => item["dt_txt"].toString().contains("12:00:00"))
                .toList();

        setState(() {
          _donneesMeteo = dataMeteo;
          _donneesPrevisions = previsions;
        });
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              "Ville non trouvée ou erreur API (code: ${reponseMeteo.statusCode})",
            ),
          ),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Erreur de connexion : $e")));
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose(); // ✅ libère le controller
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text("Application Météo")),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: _getBackgroundColors(),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: ListView(
            children: [
              TextField(
                controller: _controller,
                decoration: InputDecoration(
                  filled: true,
                  fillColor: Colors.white.withOpacity(0.8),
                  labelText: "Entrez le nom d'une ville",
                  border: OutlineInputBorder(),
                ),
              ),
              SizedBox(height: 10),
              ElevatedButton(
                onPressed: _recupererDonnees,
                child: Text("Obtenir la météo"),
              ),
              SizedBox(height: 20),
              if (_isLoading) Center(child: CircularProgressIndicator()),
              if (_donneesMeteo != null)
                DonneesMeteoWidget(donneesMeteo: _donneesMeteo!),
              if (_donneesPrevisions != null)
                PrevisionsWidget(previsions: _donneesPrevisions!),
            ],
          ),
        ),
      ),
    );
  }
}

// 🌡️ Widget météo actuelle
class DonneesMeteoWidget extends StatelessWidget {
  final Map<String, dynamic> donneesMeteo;

  DonneesMeteoWidget({required this.donneesMeteo});

  @override
  Widget build(BuildContext context) {
    final temperature = donneesMeteo["main"]["temp"].toString();
    final description = donneesMeteo["weather"][0]["description"];
    final humidite = donneesMeteo["main"]["humidity"].toString();
    final vent = donneesMeteo["wind"]["speed"].toString();
    final icone = donneesMeteo["weather"][0]["icon"];

    return Card(
      margin: EdgeInsets.all(10),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      elevation: 4,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            Image.network(
              "https://openweathermap.org/img/wn/$icone@2x.png",
              width: 100,
              height: 100,
            ),
            SizedBox(height: 10),
            Text(
              "Température : $temperature °C",
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            Text(
              "Description : $description",
              style: TextStyle(fontSize: 18, fontStyle: FontStyle.italic),
            ),
            SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                Column(
                  children: [
                    Icon(Icons.water_drop, color: Colors.blue),
                    Text("Humidité : $humidite %"),
                  ],
                ),
                Column(
                  children: [
                    Icon(Icons.air, color: Colors.green),
                    Text("Vent : $vent m/s"),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// 📅 Widget prévisions 5 jours
class PrevisionsWidget extends StatelessWidget {
  final List<dynamic> previsions;

  PrevisionsWidget({required this.previsions});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          "Prévisions sur 5 jours",
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        SizedBox(height: 10),
        Container(
          height: 180,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: previsions.length,
            itemBuilder: (context, index) {
              final prev = previsions[index];
              final date = prev["dt_txt"].toString().substring(0, 10);
              final temp = prev["main"]["temp"].toString();
              final desc = prev["weather"][0]["description"];
              final icone = prev["weather"][0]["icon"];

              return Card(
                margin: EdgeInsets.symmetric(horizontal: 8),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                elevation: 3,
                child: Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        date,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Image.network(
                        "https://openweathermap.org/img/wn/$icone@2x.png",
                        width: 60,
                        height: 60,
                      ),
                      Text(
                        "$temp °C",
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        desc,
                        style: TextStyle(
                          fontSize: 14,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
