@IsTest
private class PartProductServiceTest {
    @testSetup
    static void setupData() {
        
        // Create Product (existing product scenario)
        Product2 existingProduct = new Product2(
            Name = 'Existing Part',
            ProductCode = 'P-100',
            IsActive = true
        );
        insert existingProduct;
        
        // Create Parts
        List<SQX_Part__c> parts = new List<SQX_Part__c>{
            new SQX_Part__c(
                Name = 'Existing Part',
                Part_Number__c = 'P-100',
                Active__c = true
            ),
                new SQX_Part__c(
                    Name = 'New Part',
                    Part_Number__c = 'P-200',
                    Active__c = true
                )
                };
                    insert parts;
    }
    
    private static User createUser(String profileName) {
        
        Profile p = [
            SELECT Id FROM Profile WHERE Name = :profileName LIMIT 1
        ];
        
        String uniqueValue = String.valueOf(DateTime.now().getTime());
        
        return new User(
            ProfileId = p.Id,
            Username = profileName.replace(' ', '') + uniqueValue + '@test.com',
            Email = 'testuser@test.com',
            Alias = 'tusr',
            TimeZoneSidKey = 'Asia/Kolkata',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            LastName = 'Test'
        );
    }

    
    @IsTest
    static void testSync_AsAuthorizedAdmin() {
        
        // Create System Admin user
        User adminUser = createUser('System Administrator');
        insert adminUser;
        
        // Assign Permission Set
        PermissionSet ps = [
            SELECT Id FROM PermissionSet WHERE Name = 'CQ_Product_Admin' LIMIT 1
        ];
        insert new PermissionSetAssignment(
            AssigneeId = adminUser.Id,
            PermissionSetId = ps.Id
        );
        
        System.runAs(adminUser) {
            
            Test.startTest();
            PartProductService.syncParts();
            Test.stopTest();
        }
        
        // Assert Parts updated
        List<SQX_Part__c> parts = [
            SELECT Product__c, Part_Number__c
            FROM SQX_Part__c
            WHERE Active__c = true
        ];
        
        System.assertEquals(2, parts.size());
        
        for (SQX_Part__c part : parts) {
            System.assertNotEquals(
                null,
                part.Product__c,
                'Each active part should be linked to a product'
            );
        }
        
        // Assert Products count
        List<Product2> products = [
            SELECT Id FROM Product2 WHERE ProductCode IN ('P-100', 'P-200')
        ];
        System.assertEquals(2, products.size());
    }
    
    @IsTest
    static void testSync_AsStandardUser_ShouldFail() {
        
        User stdUser = createUser('Standard User');
        insert stdUser;
        
        Boolean exceptionThrown = false;
        
        System.runAs(stdUser) {
            try {
                Test.startTest();
                PartProductService.syncParts();
                Test.stopTest();
            } catch (SecurityException e) {
                exceptionThrown = true;
            }
        }
        
        System.assertEquals(
            true,
            exceptionThrown,
            'Standard user should not be allowed to execute sync'
        );
    }   
}