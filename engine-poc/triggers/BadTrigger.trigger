// [PMD custom] TriggerNamingConvention: name must be <Package>_<sObject>Trigger
trigger BadTrigger on Account (before insert) {
    System.debug('bad');
}
