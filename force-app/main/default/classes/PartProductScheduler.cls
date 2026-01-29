global class PartProductScheduler implements Schedulable {

    global void execute(SchedulableContext sc) {
        PartProductService.syncParts();
    }
}