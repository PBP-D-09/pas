import '../entities/account.dart';
import '../repositories/accounts_repository.dart';

class GetAccount {
  const GetAccount(this.repository);

  final AccountsRepository repository;

  Future<Account?> call() => repository.restoreAccount();
}
