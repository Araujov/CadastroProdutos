import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

void main() {
  runApp(const MyApp());
}

const _baseUrl = 'https://69ceaede33a09f831b7ddbe7.mockapi.io/agenda';

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Cadastro',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        useMaterial3: true,
      ),
      home: const ContactListPage(),
    );
  }
}

class Contact {
  Contact({required this.id, required this.nome, required this.categoria});

  final String id;
  final String nome;
  final String categoria;

  factory Contact.fromJson(Map<String, dynamic> json) => Contact(
        id: json['id']?.toString() ?? '',
        nome: json['nome']?.toString() ?? '',
        categoria: json['categoria']?.toString() ?? '',
      );

  Map<String, dynamic> toJson() => {
        'nome': nome,
        'categoria': categoria,
      };
}

class ContactListPage extends StatefulWidget {
  const ContactListPage({super.key});

  @override
  State<ContactListPage> createState() => _ContactListPageState();
}

class _ContactListPageState extends State<ContactListPage> {
  final _scaffoldMessengerKey = GlobalKey<ScaffoldMessengerState>();
  final List<Contact> _contacts = [];
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _fetchContacts();
  }

  Future<void> _fetchContacts() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final response = await http.get(Uri.parse(_baseUrl));

      if (response.statusCode != 200) {
        throw Exception('Erro ao carregar os produtos (status: ${response.statusCode})');
      }

      final data = jsonDecode(response.body);
      if (data is! List) {
        throw Exception('Resposta inesperada');
      }

      setState(() {
        _contacts
          ..clear()
          ..addAll(data.map((e) => Contact.fromJson(e as Map<String, dynamic>)));
      });
    } catch (e) {
      setState(() {
        _errorMessage = e.toString();
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _addContact({required String nome, required String categoria}) async {
    final scaffoldMessenger = _scaffoldMessengerKey.currentState;
    try {
      final response = await http.post(
        Uri.parse(_baseUrl),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'nome': nome,
          'categoria': categoria,
        }),
      );

      if (response.statusCode != 201 && response.statusCode != 200) {
        throw Exception('Erro ao cadastrar produto (status: ${response.statusCode})');
      }

      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final created = Contact.fromJson(data);

      setState(() {
        _contacts.insert(0, created);
      });

      scaffoldMessenger?.showSnackBar(
        const SnackBar(content: Text('Produto salvo com sucesso!')),
      );
    } catch (e) {
      scaffoldMessenger?.showSnackBar(
        SnackBar(content: Text('Erro ao salvar: $e')),
      );
    }
  }

  Future<void> _deleteContact(Contact contact) async {
    final scaffoldMessenger = _scaffoldMessengerKey.currentState;
    try {
      final response = await http.delete(Uri.parse('$_baseUrl/${contact.id}'));

      if (response.statusCode != 200 && response.statusCode != 204) {
        throw Exception('Erro ao excluir o produto (status: ${response.statusCode})');
      }

      setState(() {
        _contacts.removeWhere((c) => c.id == contact.id);
      });

      scaffoldMessenger?.showSnackBar(
        const SnackBar(content: Text('Produto excluído com sucesso!')),
      );
    } catch (e) {
      scaffoldMessenger?.showSnackBar(
        SnackBar(content: Text('Erro ao excluir: $e')),
      );
    }
  }

  Future<void> _confirmDelete(Contact contact) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Excluir Produto'),
        content: Text('Deseja excluir "${contact.nome}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Excluir'),
          ),
        ],
      ),
    );

    if (shouldDelete == true) {
      await _deleteContact(contact);
    }
  }

  void _showAddContactSheet() {
    final formKey = GlobalKey<FormState>();
    final nameController = TextEditingController();
    final phoneController = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        return Padding(
          padding: EdgeInsets.only(
            left: 16,
            right: 16,
            top: 16,
            bottom: MediaQuery.of(context).viewInsets.bottom + 16,
          ),
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Novo Produto',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: nameController,
                  decoration: const InputDecoration(labelText: 'Nome'),
                  validator: (value) => (value == null || value.trim().isEmpty)
                      ? 'Informe o nome do produto'
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: phoneController,
                  decoration: const InputDecoration(labelText: 'Categoria'),
                  keyboardType: TextInputType.phone,
                  validator: (value) => (value == null || value.trim().isEmpty)
                      ? 'Informe a categoria'
                      : null,
                ),
                const SizedBox(height: 20),
                ElevatedButton(
                  onPressed: () async {
                    if (formKey.currentState?.validate() != true) return;

                    Navigator.of(context).pop();
                    await _addContact(
                      nome: nameController.text.trim(),
                      categoria: phoneController.text.trim(),
                    );
                  },
                  child: const Text('Salvar'),
                ),
                const SizedBox(height: 12),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Erro: $_errorMessage',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.red),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _fetchContacts,
                child: const Text('Tentar novamente'),
              ),
            ],
          ),
        ),
      );
    }

    if (_contacts.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Nenhum produto cadastrado.'),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _fetchContacts,
              child: const Text('Atualizar'),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _fetchContacts,
      child: ListView.separated(
        padding: const EdgeInsets.only(top: 8, bottom: 80),
        itemCount: _contacts.length,
        separatorBuilder: (context, index) => const Divider(height: 1),
        itemBuilder: (context, index) {
          final item = _contacts[index];
          return ListTile(
            title: Text(item.nome),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(item.categoria),
                const SizedBox(height: 4),
                Text('ID: ${item.id}', style: const TextStyle(fontSize: 12)),
              ],
            ),
            trailing: IconButton(
              icon: const Icon(Icons.delete_outline),
              onPressed: () => _confirmDelete(item),
              tooltip: 'Excluir Produto',
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ScaffoldMessenger(
      key: _scaffoldMessengerKey,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Lista de Produtos'),
          centerTitle: true,
        ),
        body: _buildBody(),
        floatingActionButton: FloatingActionButton(
          onPressed: _showAddContactSheet,
          tooltip: 'Adicionar Produto',
          child: const Icon(Icons.add),
        ),
      ),
    );
  }
}
