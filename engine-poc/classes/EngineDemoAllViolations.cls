// One class with every Apex violation. Comments name the rules expected to fire on each block.
// [PMD] ClassNamingConventions (no <Package>_ prefix), ApexSharingViolations, AvoidGlobalModifier
// [PMD custom] BatchOrScheduleClassSuffix (implements Schedulable but does not end with Schedule)
global class EngineDemoAllViolations implements Schedulable {
    // [PMD] FieldNamingConventions (constant not in SNAKE_CASE)
    public static final String partnerName = 'Care360';
    private static final String ENDPOINT = 'http://api.example.com/v1/accounts';
    public static final Id DEFAULT_OWNER = '005000000000001AAA';
    public String name;

    // [REGEX] AvoidTermsWithImplicitBias
    private Boolean whitelist = true;

    // [PMD custom] TypeNameMustBeCapitalised (regex engine): lowercase data type
    private static string badField = 'a';

    public void execute(SchedulableContext context) {
    }

    // [PMD] OperationWithLimitsInLoop, ApexCRUDViolation, MethodNamingConventions; [SFGE] AvoidDatabaseOperationInLoop
    // [PMD custom] DmlMustBeInTryCatch
    public void UpdateAll(List<Id> ids) {
        for (Id accId : ids) {
            Account acc = [SELECT Id, Name FROM Account WHERE Id = :accId];
            acc.Name = 'x';
            update acc;
        }
    }

    // [PMD] ApexSOQLInjection, ApexCRUDViolation
    public List<Account> findByName(String searchName) {
        return Database.query('SELECT Id FROM Account WHERE Name = \'' + searchName + '\'');
    }

    // [PMD] AvoidNonRestrictiveQueries
    public List<Account> allAccounts() {
        return [SELECT Id FROM Account];
    }

    // [PMD] EmptyCatchBlock, AvoidDebugStatements, DebugsShouldUseLoggingLevel, UnusedLocalVariable
    public void riskyWork() {
        Integer unused = 5;
        try {
            insert new Account(Name = 'Demo');
        } catch (Exception e) {
        }
        System.debug('done');
    }

    // [PMD custom] NoHardcodedEndpoints; [PMD] ApexInsecureEndpoint, ApexSuggestUsingNamedCred, AvoidHardcodedCredentialsInHttpHeader
    public void callPartner() {
        HttpRequest req = new HttpRequest();
        req.setEndpoint(ENDPOINT);
        req.setHeader('Authorization', 'Bearer abc123');
    }

    // [PMD] IfStmtsMustUseBraces, LocalVariableNamingConventions
    // [PMD custom] NoOneLetterVariablesOutsideLoops, TypeNameMustBeCapitalised (regex engine); [PMD] AvoidBooleanMethodParameters
    public void accountSummary(Boolean flag) {
        Integer x = 1;
        string Local_Name = 'abc';
        if (flag) x++;
    }

    // [PMD custom] DmlMustBeInTryCatch, TypeNameMustBeCapitalised (regex engine)
    public static void saveWithoutTryCatch(List<Account> accounts) {
        integer count = accounts.size();
        insert accounts;
    }

    // [PMD custom] OverloadedMethodsMustBeTogether: joinText is split by two other methods
    public static String joinText(String first) {
        return first;
    }

    public static Integer countAll() {
        return 0;
    }

    public static Boolean isReady() {
        return true;
    }

    public static String joinText(String first, String second) {
        return first + second;
    }

    // [SFGE] ApexFlsViolation, MissingNullCheckOnSoqlVariable, DatabaseOperationsMustUseWithSharing (no sharing keyword)
    @AuraEnabled
    public static String getOwnerName(Id accountId) {
        Account acc = [SELECT Id, Owner.Name FROM Account WHERE Id = :accountId LIMIT 1];
        return acc.Owner.Name;
    }

    // [SFGE] AvoidDatabaseOperationInLoop (entry point: @AuraEnabled)
    @AuraEnabled
    public static void saveAll(List<Account> accounts) {
        for (Account acc : accounts) {
            update acc;
        }
    }

    // [REGEX] AvoidGetHeapSizeInLoop
    public void checkHeap(List<Account> accounts) {
        for (Account acc : accounts) {
            if (Limits.getHeapSize() > 1000) {
                break;
            }
        }
    }

    // [REGEX] NoTrailingWhitespace (spaces after the semicolon) and NoMixedIndentation (a tab below)
    public void spacing() {
        Integer a = 1;   
    	Integer b = 2;
    }

    // [PMD] FieldDeclarationsShouldBeAtStart: a field declared after the methods
    public Integer lateField = 0;

    // [CPD] DetectCopyPasteForApex: the two methods below are identical apart from their names
    public Map<String, Integer> countByType(List<Account> accounts) {
        Map<String, Integer> result = new Map<String, Integer>();
        for (Account acc : accounts) {
            String key = acc.Type == null ? 'Unknown' : acc.Type;
            if (result.containsKey(key)) {
                result.put(key, result.get(key) + 1);
            } else {
                result.put(key, 1);
            }
            if (acc.AnnualRevenue != null && acc.AnnualRevenue > 1000000) {
                result.put('Large', result.containsKey('Large') ? result.get('Large') + 1 : 1);
            }
            if (acc.NumberOfEmployees != null && acc.NumberOfEmployees > 500) {
                result.put('Big', result.containsKey('Big') ? result.get('Big') + 1 : 1);
            }
            if (acc.Rating == 'Hot') {
                result.put('Hot', result.containsKey('Hot') ? result.get('Hot') + 1 : 1);
            }
        }
        return result;
    }

    public Map<String, Integer> countByKind(List<Account> accounts) {
        Map<String, Integer> result = new Map<String, Integer>();
        for (Account acc : accounts) {
            String key = acc.Type == null ? 'Unknown' : acc.Type;
            if (result.containsKey(key)) {
                result.put(key, result.get(key) + 1);
            } else {
                result.put(key, 1);
            }
            if (acc.AnnualRevenue != null && acc.AnnualRevenue > 1000000) {
                result.put('Large', result.containsKey('Large') ? result.get('Large') + 1 : 1);
            }
            if (acc.NumberOfEmployees != null && acc.NumberOfEmployees > 500) {
                result.put('Big', result.containsKey('Big') ? result.get('Big') + 1 : 1);
            }
            if (acc.Rating == 'Hot') {
                result.put('Hot', result.containsKey('Hot') ? result.get('Hot') + 1 : 1);
            }
        }
        return result;
    }
}
