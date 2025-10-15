// 1. Importar o novo ecrã para onde vamos navegar
import 'package:fisherverse/screens/create_post/create_post_screen.dart';
import 'package:fisherverse/screens/home/home_screen.dart';
import 'package:fisherverse/screens/logbook/logbook_screen.dart';
import 'package:fisherverse/screens/map/map_screen.dart';
import 'package:fisherverse/screens/profile/profile_screen.dart';
import 'package:flutter/material.dart';

class MainScaffold extends StatefulWidget {
  const MainScaffold({super.key});

  @override
  State<MainScaffold> createState() => _MainScaffoldState();
}

class _MainScaffoldState extends State<MainScaffold> {
  int _selectedIndex = 0; // Controla qual o separador ativo

  // Lista dos nossos ecrãs principais
  static const List<Widget> _widgetOptions = <Widget>[
    HomeScreen(),
    MapScreen(),
    LogbookScreen(),
    ProfileScreen(),
  ];

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index; // Atualiza o estado quando um item é tocado
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // O corpo do Scaffold mostra o widget da nossa lista que corresponde ao índice selecionado
      body: _widgetOptions.elementAt(_selectedIndex),

      // 2. Adicionar o Botão Flutuante (Floating Action Button)
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          // Navegar para o ecrã de criação de post
          Navigator.of(context).push(
            MaterialPageRoute(builder: (context) => const CreatePostScreen()),
          );
        },
        backgroundColor: Colors.blue[800],
        foregroundColor: Colors.white,
        child: const Icon(Icons.add_a_photo_outlined),
        tooltip: 'Nova Captura',
        // Adicionar uma pequena sombra para dar elevação
        elevation: 4.0,
      ),
      // 3. Centrar o botão na doca da barra de navegação
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,

      // A barra de navegação inferior
      bottomNavigationBar: BottomNavigationBar(
        // Adicionar a propriedade "type" para que o fundo não fique branco com o FAB
        type: BottomNavigationBarType.fixed,
        items: const <BottomNavigationBarItem>[
          BottomNavigationBarItem(
            icon: Icon(Icons.home_outlined),
            activeIcon: Icon(Icons.home), // Ícone diferente quando ativo
            label: 'Feed',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.map_outlined),
            activeIcon: Icon(Icons.map),
            label: 'Mapa',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.book_outlined),
            activeIcon: Icon(Icons.book),
            label: 'Diário',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person_outline),
            activeIcon: Icon(Icons.person),
            label: 'Perfil',
          ),
        ],
        currentIndex: _selectedIndex,
        selectedItemColor: Colors.blue[800], // Cor do item ativo
        unselectedItemColor: Colors.grey, // Cor dos itens inativos
        showUnselectedLabels:
            false, // Esconder os labels dos itens inativos para um look mais clean
        onTap: _onItemTapped, // Função a ser chamada quando um item é tocado
      ),
    );
  }
}
