import 'package:flutter/material.dart';
import 'dart:html' as html;
import 'dart:convert';
import 'package:http/http.dart' as http;

String _resolveWebInitialRoute() {
  final baseQuery = Uri.base.queryParameters;

  final fragment = Uri.base.fragment;
  if (fragment.isNotEmpty) {
    final fragmentUri = Uri.parse(fragment.startsWith('/') ? fragment : '/$fragment');
    final fragmentPath = fragmentUri.path.isEmpty ? '/' : fragmentUri.path;

    final mergedQuery = <String, String>{
      ...baseQuery,
      ...fragmentUri.queryParameters,
    };

    if (fragmentPath != '/') {
      return Uri(
        path: fragmentPath,
        queryParameters: mergedQuery.isEmpty ? null : mergedQuery,
      ).toString();
    }
  }

  final path = Uri.base.path.isEmpty ? '/' : Uri.base.path;
  return Uri(
    path: path,
    queryParameters: baseQuery.isEmpty ? null : baseQuery,
  ).toString();
}

void main() {
  runApp(const EbookLandingPage());
}

class EbookLandingPage extends StatelessWidget {
  const EbookLandingPage({super.key});

  @override
  Widget build(BuildContext context) {
    final initialRoute = _resolveWebInitialRoute();

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.amber),
        scaffoldBackgroundColor: const Color(0xFF181828),
        textTheme: ThemeData.dark().textTheme.apply(
          fontFamily: 'Montserrat',
        ),
      ),
      initialRoute: initialRoute,
      onGenerateRoute: (settings) {
        final uri = Uri.parse(settings.name ?? '/');

        if (uri.path == '/download') {
          return MaterialPageRoute(
            builder: (_) => LandingPageContent(
              initialSessionId: uri.queryParameters['session_id'],
              openedFromDownloadRoute: true,
            ),
          );
        }

        return MaterialPageRoute(
          builder: (_) => LandingPageContent(
            initialSessionId: uri.queryParameters['session_id'],
          ),
        );
      },
    );
  }
}

class LandingPageContent extends StatefulWidget {
  const LandingPageContent({
    super.key,
    this.initialSessionId,
    this.openedFromDownloadRoute = false,
  });

  final String? initialSessionId;
  final bool openedFromDownloadRoute;

  @override
  State<LandingPageContent> createState() => _LandingPageContentState();
}

class _LandingPageContentState extends State<LandingPageContent> with TickerProviderStateMixin {
  late final AnimationController _fadeController;
  late final AnimationController _slideController;
  late final AnimationController _scaleController;

  bool paymentSuccess = false;
  bool isCheckingPayment = false;
  bool isCreatingCheckout = false;
  String? sessionId;

  Future<void> checkPaymentStatus() async {
    if (sessionId == null || sessionId!.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Sessao de pagamento nao encontrada no retorno do Stripe.')),
      );
      return;
    }

    setState(() {
      isCheckingPayment = true;
    });

    try {
      final response = await http.get(
        Uri.parse('https://athennaserver-5c57d33a2f13.herokuapp.com/ebook-status?session_id=$sessionId'),
      );

      if (!mounted) return;

      if (response.statusCode == 200 && response.body.trim() == 'success') {
        setState(() {
          paymentSuccess = true;
        });
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Pagamento ainda nao aprovado. Tente novamente em alguns segundos.')),
        );
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Falha ao consultar pagamento. Verifique sua conexao.')),
      );
    } finally {
      if (mounted) {
        setState(() {
          isCheckingPayment = false;
        });
      }
    }
  }

  Future<void> startCheckout() async {
    if (isCreatingCheckout) return;

    setState(() {
      isCreatingCheckout = true;
    });

    try {
      final response = await http.post(
        Uri.parse('https://athennaserver-5c57d33a2f13.herokuapp.com/create-checkout-session'),
      );

      if (!mounted) return;

      if (response.statusCode != 200) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Falha ao iniciar checkout. Tente novamente.')),
        );
        return;
      }

      final dynamic decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Resposta invalida do servidor de checkout.')),
        );
        return;
      }

      final checkoutUrl = decoded['checkout_url']?.toString();
      final createdSessionId = decoded['session_id']?.toString();

      if (createdSessionId != null && createdSessionId.isNotEmpty) {
        sessionId = createdSessionId;
      }

      if (checkoutUrl == null || checkoutUrl.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Checkout URL nao retornada pelo servidor.')),
        );
        return;
      }

      html.window.location.href = checkoutUrl;
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Erro de conexao ao iniciar checkout.')),
      );
    } finally {
      if (mounted) {
        setState(() {
          isCreatingCheckout = false;
        });
      }
    }
  }

  @override
  void initState() {
    super.initState();
    _fadeController = AnimationController(vsync: this, duration: const Duration(milliseconds: 800));
    _slideController = AnimationController(vsync: this, duration: const Duration(milliseconds: 900));
    _scaleController = AnimationController(vsync: this, duration: const Duration(milliseconds: 700));
    _fadeController.forward();
    _slideController.forward();
    _scaleController.forward();

    // Suporta retorno da Stripe em ambos os formatos:
    // ?session_id=...#/download e #/download?session_id=...
    final fragmentSessionId = Uri.tryParse(Uri.base.fragment)?.queryParameters['session_id'];
    sessionId = widget.initialSessionId ?? Uri.base.queryParameters['session_id'] ?? fragmentSessionId;
    if (sessionId != null && sessionId!.isNotEmpty) {
      checkPaymentStatus();
    }

    if (widget.openedFromDownloadRoute && (sessionId == null || sessionId!.isEmpty)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Retorno sem session_id. Finalize a compra para liberar o download.')),
        );
      });
    }
  }

  @override
  void dispose() {
    _fadeController.dispose();
    _slideController.dispose();
    _scaleController.dispose();
    super.dispose();
  }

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
                // Título animado
                FadeTransition(
                  opacity: _fadeController,
                ),
                const SizedBox(height: 16),
                // Imagem animada
                ScaleTransition(
                  scale: _scaleController,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: Image.asset(
                      'assets/images/ebook_capa.jpeg',
                      width: size.width > 600 ? 350 : 250,
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                // Selo de parcerias animado
                SlideTransition(
                  position: Tween<Offset>(begin: const Offset(0, 1), end: Offset.zero).animate(_slideController),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.amber.shade700,
                      borderRadius: BorderRadius.circular(30),
                      boxShadow: [
                        BoxShadow(
                          color: Color.fromARGB(77, 255, 179, 0), // 0.3*255=77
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
                ),
                const SizedBox(height: 24),
                // Descrição
                FadeTransition(
                  opacity: _fadeController,
                  child: Text(
                    'O método que usei para transformar uma página em uma máquina de parcerias e faturamento',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Color.fromARGB(216, 255, 255, 255), // 0.85*255=216
                      fontSize: size.width > 600 ? 22 : 16,
                    ),
                  ),
                ),
                const SizedBox(height: 32),
                // Botão de ação animado
                ScaleTransition(
                  scale: _scaleController,
                  child: ElevatedButton(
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
                    onPressed: isCreatingCheckout ? null : startCheckout,
                    child: Text(isCreatingCheckout ? 'INICIANDO CHECKOUT...' : 'QUERO O EBOOK AGORA!'),
                  ),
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
                    color: Color.fromARGB(179, 255, 255, 255), // 0.7*255=179
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 40),
                // Benefícios
                _buildBenefitsSection(size),
                const SizedBox(height: 40),
                // Garantia
                _buildGuaranteeSection(size),
                const SizedBox(height: 40),
                // FAQ
                _buildFAQSection(size),
                const SizedBox(height: 40),
                // Rodapé
                _buildFooter(size),
                _buildPaymentButton(size),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBenefitsSection(Size size) {
    final benefits = [
      {'icon': Icons.star, 'text': 'Método comprovado'},
      {'icon': Icons.trending_up, 'text': 'Aumente seu faturamento'},
      {'icon': Icons.group, 'text': 'Mais parcerias'},
      {'icon': Icons.security, 'text': 'Garantia de satisfação'},
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(
          'Benefícios do Ebook',
          style: TextStyle(
            color: Colors.amber.shade700,
            fontSize: size.width > 600 ? 28 : 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 24,
          runSpacing: 16,
          alignment: WrapAlignment.center,
          children: benefits.map((b) => Column(
            children: [
              Icon(b['icon'] as IconData, color: Colors.amber.shade700, size: 36),
              const SizedBox(height: 8),
              Text(
                b['text'] as String,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          )).toList(),
        ),
      ],
    );
  }

  Widget _buildGuaranteeSection(Size size) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Color.fromARGB(38, 255, 179, 0), // 0.15*255=38
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.amber.shade700, width: 1.5),
      ),
      child: Column(
        children: [
          Icon(Icons.verified, color: Colors.amber.shade700, size: 40),
          const SizedBox(height: 12),
          Text(
            'Garantia de Satisfação',
            style: TextStyle(
              color: Colors.amber.shade700,
              fontSize: size.width > 600 ? 24 : 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  Widget _buildFAQSection(Size size) {
    final faqs = [
      {
        'q': 'O ebook serve para qualquer nicho?',
        'a': 'Sim! O método pode ser aplicado em diferentes nichos do Instagram.'
      },
      {
        'q': 'Recebo o ebook imediatamente?',
        'a': 'Sim, após a compra você recebe o ebook por e-mail.'
      },
      {
        'q': 'Preciso ter muitos seguidores?',
        'a': 'Não, o método funciona mesmo para quem está começando.'
      },
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(
          'Perguntas Frequentes',
          style: TextStyle(
            color: Colors.amber.shade700,
            fontSize: size.width > 600 ? 28 : 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 16),
        Column(
          children: faqs.map((f) => Container(
            margin: const EdgeInsets.symmetric(vertical: 8),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Color.fromARGB(15, 255, 255, 255), // 0.06*255=15
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.amber.shade700, width: 1),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(f['q']!, style: TextStyle(color: Colors.amber.shade700, fontWeight: FontWeight.bold)),
                const SizedBox(height: 6),
                Text(f['a']!, style: const TextStyle(color: Colors.white)),
              ],
            ),
          )).toList(),
        ),
      ],
    );
  }

  Widget _buildFooter(Size size) {
    const String instagramUrl = 'https://www.instagram.com/aquieleiria/';
    const String instagramIconUrl = 'https://repo-estrelas-leiria.s3.us-east-1.amazonaws.com/patrocinadores/AQUEI-E-LEIRIA.png';
    return Column(
      children: [
        Divider(color: Color.fromARGB(51, 255, 255, 255)),
        const SizedBox(height: 12),
        Text(
          '© 2026 Rafael Melo | Todos os direitos reservados',
          style: TextStyle(color: Color.fromARGB(153, 255, 255, 255), fontSize: 14),
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            GestureDetector(
              onTap: () {
                html.window.open(instagramUrl, '_blank');
              },
              child: Image.network(
                instagramIconUrl,
                width: 148,
                height: 148,
                fit: BoxFit.contain,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildPaymentButton(Size size) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: paymentSuccess
        ? ElevatedButton.icon(
            icon: const Icon(Icons.download, color: Colors.black),
            label: const Text('Baixar Ebook', style: TextStyle(color: Colors.black)),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.amber.shade700,
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
              textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
              elevation: 8,
            ),
            onPressed: () {
              html.window.open('https://ebook-poder-decisao.s3.sa-east-1.amazonaws.com/Instagram+do+Zero.pdf', '_blank');
            },
          )
        : Column(
            children: [
              ElevatedButton.icon(
                icon: const Icon(Icons.payment, color: Colors.black),
                label: Text(
                  isCreatingCheckout ? 'Iniciando checkout...' : 'Comprar com Stripe',
                  style: const TextStyle(color: Colors.black),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.amber.shade700,
                  padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                  textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                  elevation: 8,
                ),
                onPressed: isCreatingCheckout ? null : startCheckout,
              ),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: (isCheckingPayment || sessionId == null || sessionId!.isEmpty)
                    ? null
                    : checkPaymentStatus,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                ),
                child: Text(
                  isCheckingPayment ? 'Verificando pagamento...' : 'Verificar pagamento',
                  style: const TextStyle(color: Colors.white),
                ),
              ),
            ],
          ),
    );
  }
}
