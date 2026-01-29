public with sharing class PartProductService {

    public static void syncParts() {

        //Authorization
        if (!isAuthorizedUser()) {
            throw new SecurityException(
                'Only System Administrators with CQ Product Admin permission can execute this job.'
            );
        }

        //Fetch active parts without product
        List<SQX_Part__c> partsToProcess = [
            SELECT Id, Name, Part_Number__c, Product__c
            FROM SQX_Part__c
            WHERE Active__c = true
            AND Product__c = null
        ];

        if (partsToProcess.isEmpty()) {
            return; // nothing to process
        }

        //Collect Part Numbers
        Set<String> partNumbers = new Set<String>();
        for (SQX_Part__c part : partsToProcess) {
            if (part.Part_Number__c != null) {
                partNumbers.add(part.Part_Number__c);
            }
        }

        //Query existing products
        Map<String, Product2> productByCode = new Map<String, Product2>();
        for (Product2 prod : [
            SELECT Id, Name, ProductCode
            FROM Product2
            WHERE ProductCode IN :partNumbers
        ]) {
            productByCode.put(prod.ProductCode, prod);
        }

        //Prepare DML lists
        List<Product2> productsToInsert = new List<Product2>();
        List<SQX_Part__c> partsToUpdate = new List<SQX_Part__c>();

        //Match or create products
        for (SQX_Part__c part : partsToProcess) {

            if (productByCode.containsKey(part.Part_Number__c)) {
                // Existing product
                part.Product__c = productByCode.get(part.Part_Number__c).Id;
            } else {
                // New product
                Product2 newProduct = new Product2(
                    Name = part.Name,
                    ProductCode = part.Part_Number__c,
                    IsActive = true
                );
                productsToInsert.add(newProduct);
            }
        }

        //Insert new products
        if (!productsToInsert.isEmpty()) {
            insert productsToInsert;

            // Add newly created products to map
            for (Product2 p : productsToInsert) {
                productByCode.put(p.ProductCode, p);
            }

            // Link parts to newly created products
            for (SQX_Part__c part : partsToProcess) {
                if (part.Product__c == null &&
                    productByCode.containsKey(part.Part_Number__c)) {
                    part.Product__c = productByCode.get(part.Part_Number__c).Id;
                }
            }
        }

        //Update parts
        for (SQX_Part__c part : partsToProcess) {
            if (part.Product__c != null) {
                partsToUpdate.add(part);
            }
        }

        if (!partsToUpdate.isEmpty()) {
            update partsToUpdate;
        }
    }


    private static Boolean isAuthorizedUser() {
        return isSystemAdmin() && hasProductAdminPermission();
    }

    private static Boolean isSystemAdmin() {
        Profile p = [
            SELECT Name
            FROM Profile
            WHERE Id = :UserInfo.getProfileId()
            LIMIT 1
        ];
        return p.Name == 'System Administrator';
    }

    private static Boolean hasProductAdminPermission() {
        return [
            SELECT COUNT()
            FROM PermissionSetAssignment
            WHERE AssigneeId = :UserInfo.getUserId()
            AND PermissionSet.Name = 'CQ_Product_Admin'
        ] > 0;
    }
}