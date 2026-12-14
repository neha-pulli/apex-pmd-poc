// Intentionally violates the two custom rules in config/custom-rules.xml.
public with sharing class CustomRuleDemo {
    public static void SendToPartner(String payload) {
        HttpRequest req = new HttpRequest();
        req.setEndpoint('https://api.example.com/v1/orders');
        req.setMethod('POST');
        req.setBody(payload);
        new Http().send(req);
    }
}
