public with sharing class GoodAccountService {
    public static void updateAccounts(Set<Id> accountIds) {
        List<Account> accounts = [SELECT Id, Name FROM Account WHERE Id IN :accountIds WITH USER_MODE];
        for (Account acc : accounts) {
            acc.Name = acc.Name + ' Updated';
        }
        update as user accounts;
    }
}
