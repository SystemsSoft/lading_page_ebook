import 'package:flutter/material.dart';

void main() {
  runApp(const EbookLandingPage());
}

class EbookLandingPage extends StatelessWidget {
  const EbookLandingPage({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.amber),
        scaffoldBackgroundColor: const Color(0xFF181828),
        textTheme: ThemeData.dark().textTheme.apply(
          fontFamily: 'Montserrat',
        ),
      ),
      home: const LandingPageContent(),
    );
  }
}

class LandingPageContent extends StatelessWidget {
  const LandingPageContent({super.key});

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 32.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const SizedBox(height: 16),
                // Imagem do ebook
                ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Image.asset(
                    'assets/images/ebook_capa.jpeg', // Substitua pelo nome correto
                    width: size.width > 600 ? 350 : 250,
                    fit: BoxFit.cover,
                  ),
                ),
                const SizedBox(height: 24),
                // Selo de parcerias
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.amber.shade700,
                    borderRadius: BorderRadius.circular(30),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.amber.withOpacity(0.3),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: const Text(
                    '+450 PARCERIAS FECHADAS',
                    style: TextStyle(
                      color: Colors.black,
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                // Descrição
                Text(
                  'O método que usei para transformar uma página em uma máquina de parcerias e faturamento',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.85),
                    fontSize: size.width > 600 ? 22 : 16,
                  ),
                ),
                const SizedBox(height: 32),
                // Botão de ação
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.amber.shade700,
                    foregroundColor: Colors.black,
                    padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 18),
                    textStyle: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(30),
                    ),
                    elevation: 8,
                  ),
                  onPressed: () {
                    // TODO: Adicionar ação de compra/download
                  },
                  child: const Text('QUERO O EBOOK AGORA!'),
                ),
                const SizedBox(height: 32),
                // Autor
                Text(
                  'Rafael Melo',
                  style: TextStyle(
                    color: Colors.amber.shade700,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                // Garantia/benefícios
                Text(
                  'Aproveite o método comprovado e transforme seu Instagram em uma máquina de parcerias!',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.7),
                    fontSize: 16,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
