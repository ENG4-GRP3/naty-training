import '../../../domain/models/app_exception.dart';
import '../../../domain/models/business_model.dart';
import '../../../utils/result.dart';
import 'business_repository.dart';

/// The companies of the mock data: ten of them, a few registered this month
/// so "Novas Empresas (Mês)" has something to count.
List<BusinessModel> seedBusinesses({DateTime? now}) {
  final today = now ?? DateTime.now();
  // Day 1 at 09:00 is in this month whatever today is
  DateTime thisMonth(int day) => DateTime(today.year, today.month, day, 9);
  DateTime monthsAgo(int months, int day) =>
      DateTime(today.year, today.month - months, day, 9);

  return [
    BusinessModel(
      id: 'business-mock-0',
      name: 'Duolingo Br',
      cnpj: '15120464000109',
      cep: '85900060',
      address: 'Rua Pernambuco, 1200 - Centro, Toledo - PR',
      phone: '45999990001',
      email: 'contato@duolingo.example',
      situation: BusinessSituation.pending,
      createdAt: thisMonth(1),
    ),
    BusinessModel(
      id: 'business-mock-1',
      name: 'Atlas Logística',
      cnpj: '48055059000100',
      cep: '85900000',
      address: 'Av. Parigot de Souza, 85 - Jardim Gisela, Toledo - PR',
      phone: '4533330004',
      situation: BusinessSituation.active,
      createdAt: monthsAgo(3, 12),
    ),
    BusinessModel(
      id: 'business-mock-2',
      name: 'Horizonte Alimentos',
      cnpj: '12345678000195',
      cep: '85903010',
      address: 'Rua Barão do Rio Branco, 410 - Vila Pioneiro, Toledo - PR',
      situation: BusinessSituation.active,
      createdAt: thisMonth(1),
    ),
    BusinessModel(
      id: 'business-mock-3',
      name: 'Nova Era Educação',
      cnpj: '23456789000112',
      cep: '85851000',
      address: 'Av. Brasil, 2500 - Centro, Cascavel - PR',
      situation: BusinessSituation.inactive,
      createdAt: monthsAgo(8, 3),
    ),
    BusinessModel(
      id: 'business-mock-4',
      name: 'Rota Sul Transportes',
      cnpj: '34567890000123',
      cep: '85810000',
      address: 'Rod. BR-277, km 590 - Cascavel - PR',
      phone: '45988887777',
      email: 'operacao@rotasul.example',
      situation: BusinessSituation.pending,
      createdAt: monthsAgo(1, 20),
    ),
    BusinessModel(
      id: 'business-mock-5',
      name: 'Vitória Farma',
      cnpj: '45678901000134',
      cep: '85902030',
      address: 'Rua Raimundo Leonardi, 77 - Centro, Toledo - PR',
      situation: BusinessSituation.active,
      createdAt: thisMonth(1),
    ),
    BusinessModel(
      id: 'business-mock-6',
      name: 'Campo Verde Agro',
      cnpj: '56789012000145',
      cep: '85925000',
      address: 'Linha São Francisco, s/n - Nova Santa Rosa - PR',
      situation: BusinessSituation.active,
      createdAt: monthsAgo(5, 28),
    ),
    BusinessModel(
      id: 'business-mock-7',
      name: 'Prisma Tecnologia',
      cnpj: '67890123000156',
      cep: '85904040',
      address: 'Rua Sete de Setembro, 930 - Centro, Toledo - PR',
      email: 'ti@prisma.example',
      situation: BusinessSituation.pending,
      createdAt: monthsAgo(2, 9),
    ),
    BusinessModel(
      id: 'business-mock-8',
      name: 'Estrela Têxtil',
      cnpj: '78901234000167',
      cep: '85905050',
      address: 'Av. Maripá, 4100 - Jardim La Salle, Toledo - PR',
      situation: BusinessSituation.inactive,
      createdAt: monthsAgo(11, 15),
    ),
    BusinessModel(
      id: 'business-mock-9',
      name: 'Porto Alto Contabilidade',
      cnpj: '89012345000178',
      cep: '85906060',
      address: 'Rua Guarani, 150 - Vila Industrial, Toledo - PR',
      situation: BusinessSituation.active,
      createdAt: monthsAgo(4, 6),
    ),
  ];
}

/// In-memory [BusinessRepository] for `USE_MOCKS=true` and for tests, over
/// [seedBusinesses]. Like the database, CNPJ and CEP are unique, so a repeat
/// is refused with the server's 409.
class BusinessRepositoryMock implements BusinessRepository {
  BusinessRepositoryMock({
    this.latency = const Duration(milliseconds: 400),
    List<BusinessModel>? seed,
  }) : _items = [...(seed ?? seedBusinesses())];

  final Duration latency;
  final List<BusinessModel> _items;
  int _nextId = 1;

  static const _conflict = ApiException(
    'Os dados conflitam com um registro existente',
    statusCode: 409,
  );

  static const _notFound = ApiException(
    'Empresa não encontrada',
    statusCode: 404,
  );

  @override
  Future<Result<List<BusinessModel>>> getBusinesses() async {
    await Future<void>.delayed(latency);
    return Result.ok([..._items]..sort(BusinessModel.compareByName));
  }

  @override
  Future<Result<BusinessModel>> create(BusinessDraft draft) async {
    await Future<void>.delayed(latency);
    if (_clashes(draft)) return const Result.error(_conflict);

    final business = BusinessModel(
      id: 'business-mock-new-${_nextId++}',
      name: draft.name.trim(),
      cnpj: draft.cnpj,
      phone: _orNull(draft.phone),
      email: _orNull(draft.email),
      cep: _orNull(draft.cep),
      address: _orNull(draft.address),
      situation: draft.situation,
      createdAt: DateTime.now(),
    );
    _items.add(business);
    return Result.ok(business);
  }

  @override
  Future<Result<BusinessModel>> update(String id, BusinessDraft draft) async {
    await Future<void>.delayed(latency);
    final index = _items.indexWhere((b) => b.id == id);
    if (index == -1) return const Result.error(_notFound);
    if (_clashes(draft, ignoring: id)) return const Result.error(_conflict);

    final business = _items[index].copyWith(
      name: draft.name.trim(),
      cnpj: draft.cnpj,
      phone: _orNull(draft.phone),
      email: _orNull(draft.email),
      cep: _orNull(draft.cep),
      address: _orNull(draft.address),
      situation: draft.situation,
    );
    _items[index] = business;
    return Result.ok(business);
  }

  @override
  Future<Result<void>> delete(String id) async {
    await Future<void>.delayed(latency);
    final before = _items.length;
    _items.removeWhere((b) => b.id == id);
    if (_items.length == before) return const Result.error(_notFound);
    return const Result.ok(null);
  }

  bool _clashes(BusinessDraft draft, {String? ignoring}) => _items.any(
    (b) =>
        b.id != ignoring &&
        (b.cnpj == draft.cnpj || (draft.cep.isNotEmpty && b.cep == draft.cep)),
  );

  static String? _orNull(String value) {
    final text = value.trim();
    return text.isEmpty ? null : text;
  }
}
