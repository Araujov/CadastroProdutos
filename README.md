# Agenda Flutter (API CRUD)

Este repositório contém um app Flutter simples que consome uma API REST (MockAPI) para listar, cadastrar e excluir contatos.

A API usada é:
- `https://69bc4f580915748735bbd1ca.mockapi.io/myagenda`

---

## ✅ Objetivo

Criar um app Flutter que:

1. Busca (GET) a lista de contatos e exibe em uma lista.
2. Cadastra (POST) novos contatos via formulário.
3. Exclui (DELETE) contatos da API.

---

## 🧰 Requisitos

- Flutter instalado (siga https://docs.flutter.dev/get-started/install)
- Editor de código (VS Code, Android Studio, etc.)

---

## 🛠️ Passo a passo (step by step)

### 1) Criar o projeto Flutter

```bash
flutter create proj19032026agenda
cd proj19032026agenda
```

### 2) Adicionar dependência HTTP

No arquivo `pubspec.yaml`, adicione:

```yaml
dependencies:
  http: ^1.6.0
```

Em seguida, execute:

```bash
flutter pub get
```

### 3) Implementar a UI + chamadas REST

Substitua todo o conteúdo de `lib/main.dart` pelo código abaixo:

```dart
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

void main() {
  runApp(const MyApp());
}

const _baseUrl = 'https://69bc4f580915748735bbd1ca.mockapi.io/myagenda';

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Minha Agenda',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        useMaterial3: true,
      ),
      home: const ContactListPage(),
    );
  }
}

class Contact {
  Contact({required this.id, required this.nome, required this.telefone});

  final String id;
  final String nome;
  final String telefone;

  factory Contact.fromJson(Map<String, dynamic> json) => Contact(
        id: json['id']?.toString() ?? '',
        nome: json['nome']?.toString() ?? '',
        telefone: json['telefone']?.toString() ?? '',
      );

  Map<String, dynamic> toJson() => {
        'nome': nome,
        'telefone': telefone,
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
        throw Exception('Erro ao carregar contatos (status: ${response.statusCode})');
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

  Future<void> _addContact({required String nome, required String telefone}) async {
    final scaffoldMessenger = _scaffoldMessengerKey.currentState;
    try {
      final response = await http.post(
        Uri.parse(_baseUrl),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'nome': nome,
          'telefone': telefone,
        }),
      );

      if (response.statusCode != 201 && response.statusCode != 200) {
        throw Exception('Erro ao cadastrar contato (status: ${response.statusCode})');
      }

      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final created = Contact.fromJson(data);

      setState(() {
        _contacts.insert(0, created);
      });

      scaffoldMessenger?.showSnackBar(
        const SnackBar(content: Text('Contato salvo com sucesso!')),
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
        throw Exception('Erro ao excluir contato (status: ${response.statusCode})');
      }

      setState(() {
        _contacts.removeWhere((c) => c.id == contact.id);
      });

      scaffoldMessenger?.showSnackBar(
        const SnackBar(content: Text('Contato excluído com sucesso!')),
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
        title: const Text('Excluir contato'),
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
                  'Novo contato',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: nameController,
                  decoration: const InputDecoration(labelText: 'Nome'),
                  validator: (value) => (value == null || value.trim().isEmpty)
                      ? 'Informe o nome'
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: phoneController,
                  decoration: const InputDecoration(labelText: 'Telefone'),
                  keyboardType: TextInputType.phone,
                  validator: (value) => (value == null || value.trim().isEmpty)
                      ? 'Informe o telefone'
                      : null,
                ),
                const SizedBox(height: 20),
                ElevatedButton(
                  onPressed: () async {
                    if (formKey.currentState?.validate() != true) return;

                    Navigator.of(context).pop();
                    await _addContact(
                      nome: nameController.text.trim(),
                      telefone: phoneController.text.trim(),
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
            const Text('Nenhum contato cadastrado.'),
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
                Text(item.telefone),
                const SizedBox(height: 4),
                Text('ID: ${item.id}', style: const TextStyle(fontSize: 12)),
              ],
            ),
            trailing: IconButton(
              icon: const Icon(Icons.delete_outline),
              onPressed: () => _confirmDelete(item),
              tooltip: 'Excluir contato',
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
          title: const Text('Minha Agenda'),
          centerTitle: true,
        ),
        body: _buildBody(),
        floatingActionButton: FloatingActionButton(
          onPressed: _showAddContactSheet,
          tooltip: 'Adicionar contato',
          child: const Icon(Icons.add),
        ),
      ),
    );
  }
}
```

### 4) Execute o app

```bash
flutter run
```

---

## 📌 Como usar

- Para atualizar a lista: arraste para baixo ou reinicie o app.
- Para criar um contato: toque no botão +.
- Para excluir um contato: toque no ícone de lixeira.

---

## ✅ Próximos passos sugeridos (opcionais)

- Adicionar edição de contato (PUT/PATCH)
- Validar telefone com máscara
- Ordenar lista por nome
- Criar filtro de pesquisa
