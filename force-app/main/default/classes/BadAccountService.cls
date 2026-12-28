// Intentionally violates PMD rules so the POC has findings to demonstrate.
public class BadAccountService {
    public void updateAccounts(List<Id> accountIds) {
        for (Id accId : accountIds) {
            Account acc = [SELECT Id, Name FROM Account WHERE Id = :accId];
            acc.Name = acc.Name + ' Updated';
            update acc;
        }
    }

    public List<Account> search(String name) {
        String query = 'SELECT Id FROM Account WHERE Name = \'' + name + '\'';
        return Database.query(query);
    }

    public void swallow() {
        try {
            insert new Account(Name = 'Test');
        } catch (Exception e) {
        }
        //System.debug('done');
    }
}
