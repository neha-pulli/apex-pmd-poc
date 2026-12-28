// Test-class violations. PMD's standard test rules only inspect top-level test classes, so these cannot live in EngineDemoAllViolations.
// [PMD] ApexUnitTestShouldNotUseSeeAllDataTrue, ClassNamingConventions
// [PMD custom] TestClassMustBePrivate, TestClassShouldUseTestSetup, TestClassShouldUseTestDataFactory
@IsTest(SeeAllData=true)
public class EngineDemoBadTests {
    // [PMD] ApexUnitTestClassShouldHaveAsserts, ApexUnitTestClassShouldHaveRunAs; [PMD custom] TestMethodShouldUseStartStopTest
    @IsTest
    static void testAccounts() {
        new EngineDemoAllViolations().allAccounts();
    }

    // [PMD] ApexUnitTestMethodShouldHaveIsTestAnnotation, ApexAssertionsShouldIncludeMessage; [PMD custom] TestMethodShouldUseStartStopTest
    static testMethod void oldStyle() {
        System.assertEquals(1, 1);
    }
}
