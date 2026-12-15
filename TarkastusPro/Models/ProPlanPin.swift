import Foundation

struct ProPlanPin: Codable, Equatable, Identifiable {
    let id: UUID
    let planID: UUID
    let page: Int
    let x: Double
    let y: Double
    var valid: Bool { page >= 0 && x.isFinite && y.isFinite && (0...1).contains(x) && (0...1).contains(y) }
}

struct ProPlanTarget: Identifiable {
    let id: UUID
    let number: Int
    let prefix: String
    var label: String { prefix + String(number) }
}

extension ProDraft {
    var planTargets: [ProPlanTarget] {
        fireEntries.map { ProPlanTarget(id: $0.id, number: $0.number, prefix: "F") } +
        moisturePoints.map { ProPlanTarget(id: $0.id, number: $0.number, prefix: "M") }
    }
    var validPlanPins: [ProPlanPin] {
        let plans = Set((evidenceFiles ?? []).filter { $0.kind == .plan }.map(\.id))
        let targets = Set(planTargets.map(\.id))
        return (planPins ?? []).filter { $0.valid && plans.contains($0.planID) && targets.contains($0.id) }
    }
    mutating func setPlanPin(target: UUID, plan: UUID, page: Int, x: Double, y: Double) {
        let pin = ProPlanPin(id: target, planID: plan, page: page, x: x, y: y)
        guard pin.valid, planTargets.contains(where: { $0.id == target }),
              (evidenceFiles ?? []).contains(where: { $0.id == plan && $0.kind == .plan }) else { return }
        var next = validPlanPins.filter { $0.id != target }
        next.append(pin)
        planPins = next
    }
    mutating func removePlanPin(target: UUID) {
        planPins = validPlanPins.filter { $0.id != target }
    }
}
