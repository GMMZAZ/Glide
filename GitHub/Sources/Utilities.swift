import Foundation

enum Countdown:Equatable {
    case idle
    case running(until: Date)
    case paused(seconds: TimeInterval)

    func remaining(at now: Date) -> TimeInterval {
        switch self {
        case .idle: return 0
        case let .running(end): return max(0,end.timeIntervalSince(now))
        case let .paused(seconds): return seconds
        }
    }

    var isPaused: Bool {
        if case .paused = self { return true }
        return false
    }

    mutating func togglePause(at now: Date) {
        let left = remaining(at: now)
        guard left > 0 else { return }
        self = isPaused ? .running(until: now.addingTimeInterval(left)) : .paused(seconds: left)
    }

    mutating func extend() {
        switch self {
        case let .running(end): self = .running(until: end.addingTimeInterval(300))
        case let .paused(seconds): self = .paused(seconds: seconds + 300)
        case .idle: break
        }
    }

    mutating func expire(at now: Date) -> Bool {
        guard case let .running(end) = self, now >= end else {return false}
        self = .idle
        return true
    }

    func title(at now:Date) -> String {
        if self == .idle {return ""}
        let seconds = Int(ceil(remaining(at: now)))
        let clock = String(format:"%02d:%02d",seconds / 60,seconds % 60)
        return isPaused ? "Ⅱ " + clock : clock
    }
}

struct Measurement {
    let width:CGFloat
    let height:CGFloat
    var distance:CGFloat { hypot(width,height) }
    init(from start:CGPoint,to end:CGPoint){
        width = abs(start.x - end.x)
        height = abs(start.y - end.y)
    }
    var text:String {
        "\(Int(width.rounded())) × \(Int(height.rounded())) pt · Diagonal \(Int(distance.rounded())) pt"
    }
}

// Keep the order across gestures even when switching apps changes recency.
func stableOrder<ID:Hashable>(_ previous:[ID], available:[ID]) -> [ID] {
    let present=Set(available), known=Set(previous)
    return previous.filter {present.contains($0)} + available.filter {!known.contains($0)}
}

struct BoundedSelection {
    let count:Int
    let origin:Int
    private(set) var index:Int
    private var remainder=0.0
    private let threshold=0.092

    init(count:Int, origin:Int, forward:Bool) {
        precondition((0..<count).contains(origin))
        self.count=count
        self.origin=origin
        self.index=min(count-1, max(0,origin+(forward ? 1 : -1)))
    }

    mutating func move(_ delta:Double) -> Bool {
        let before=index
        remainder += delta
        let steps=Int(remainder/threshold)
        index=min(count-1,max(0,index+steps))
        remainder -= Double(steps)*threshold
        // Discard overshoot immediately so reversing never has to undo it.
        if (index==0 && remainder<0) || (index==count-1 && remainder>0) { remainder=0 }
        return index != before
    }
}
