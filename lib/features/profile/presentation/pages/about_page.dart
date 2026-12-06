import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:leafeat_mobile/core/theme/app_colors.dart';

class AboutPage extends StatelessWidget {
  const AboutPage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Sobre o LeafEat'),
      backgroundColor: AppColors.primary, foregroundColor: AppColors.onPrimary),
    body: ListView(
      padding: const EdgeInsets.all(24),
      children: [
        const Icon(Icons.eco, size: 80, color: AppColors.primary),
        Text('LeafEat', textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.headlineMedium),
        FutureBuilder<PackageInfo>(
          future: PackageInfo.fromPlatform(),
          builder: (context, snapshot) => Text(
            snapshot.hasData ? 'Versão ${snapshot.data!.version} (build ${snapshot.data!.buildNumber})' : 'Versão indisponível',
            textAlign: TextAlign.center,
          ),
        ),
        const Divider(height: 36),
        Text('O que é o LeafEat?', style: Theme.of(context).textTheme.titleLarge),
        const Text('Uma plataforma que conecta pessoas e estabelecimentos alimentícios, facilitando escolhas de refeições de acordo com objetivos nutricionais, preferências e restrições alimentares.'),
        const SizedBox(height: 20),
        Text('Nosso propósito', style: Theme.of(context).textTheme.titleLarge),
        const Text('Promover escolhas alimentares conscientes por meio da tecnologia, da transparência e do acesso à informação.'),
        const SizedBox(height: 20),
        Text('Base nutricional', style: Theme.of(context).textTheme.titleLarge),
        const Text('Tabela Brasileira de Composição de Alimentos (TACO), 4ª edição, e informações fornecidas pelos estabelecimentos. Os dados não substituem orientação profissional nem garantem ausência de alérgenos.'),
        const SizedBox(height: 20),
        Text('Histórico de atualizações', style: Theme.of(context).textTheme.titleLarge),
        const ListTile(contentPadding: EdgeInsets.zero, title: Text('1.0.3 — cadastro e localização'),
          subtitle: Text('Busca e enquadramento do mapa, campos cadastrais, telefone e tratamento de falhas de conexão.')),
        const ListTile(contentPadding: EdgeInsets.zero, title: Text('1.0.2 — mapa e diário alimentar'),
          subtitle: Text('Mapa OpenStreetMap, marcadores comerciais, calendário nutricional, filtros alimentares e correções cadastrais.')),
        const ListTile(contentPadding: EdgeInsets.zero, title: Text('1.0.1 — melhorias de usabilidade'),
          subtitle: Text('Galeria de fotos, preferências públicas, edição e organização dos ingredientes.')),
        const ListTile(contentPadding: EdgeInsets.zero, title: Text('1.0.0 — versão inicial de testes'),
          subtitle: Text('Busca nutricional, cardápios, receitas e avaliações.')),
      ],
    ),
  );
}
