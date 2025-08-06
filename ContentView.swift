import SwiftUI
import HealthKit // Import HealthKit

// MARK: - Core Data Models & Helper Structs

// A daily task the player can complete.
struct TaskItem: Identifiable, Equatable {
    var id = UUID()
    let name: String
    let xp: Int
    let category: SkillCategory
    var isCompleted: Bool = false
}

// The different categories for skills and tasks.
// Conformance to Codable is added to allow saving custom tasks.
enum SkillCategory: String, CaseIterable, Identifiable, Codable {
    var id: String { rawValue }
    case strength, mind, joy, vitality, awareness, flow, finance, other
}

// MARK: - NEW: Custom Task Models

// Defines the difficulty and corresponding rewards for a custom task.
enum TaskDifficulty: String, CaseIterable, Codable, Identifiable {
    var id: String { rawValue }
    case easy = "Easy"
    case medium = "Medium"
    case hard = "Hard"

    // The XP reward for each difficulty.
    var xp: Int {
        switch self {
        case .easy: return 15
        case .medium: return 30
        case .hard: return 50
        }
    }
}

// A storable model for user-created tasks.
// Codable conformance allows it to be saved easily.
struct CustomTask: Identifiable, Codable, Hashable {
    var id = UUID()
    var name: String
    var category: SkillCategory
    var difficulty: TaskDifficulty
}


// MARK: - Unified Item System Models

// The single, master struct for all items in the game.
// FIX: Added Codable conformance
struct Item: Identifiable, Hashable, Codable {
    var id = UUID()
    var name: String // Changed to var to allow for "Potent" prefix
    let description: String
    let rarity: Rarity
    let itemType: ItemType
    
    // Equippable Properties
    var slot: EquipmentSlot? = nil
    var statBonuses: [SkillCategory: Double]? = nil // e.g., [.mind: 0.05] for +5%
    var specialEffect: SpecialEffect? = nil
    
    // Consumable Properties
    var effect: ConsumableEffect? = nil
    
    // Conformance for Hashable (to be used in dictionaries)
    func hash(into hasher: inout Hasher) { hasher.combine(id) }
    static func == (lhs: Item, rhs: Item) -> Bool { lhs.id == rhs.id }
}

// Defines how an item can be used.
enum ItemType: String, Codable { // Added Codable
    case equippable, consumable, material, seed, sapling, provision // NEW: Added provision type
}

// Defines the slots where gear can be equipped.
// FIX: Added Codable conformance
enum EquipmentSlot: String, CaseIterable, Identifiable, Codable {
    var id: String { rawValue }
    case head, body, accessory
}

// Defines unique effects for equippable items
// FIX: Added Codable conformance
enum SpecialEffect: String, Hashable, Codable {
    case weeklyStreakShield // Crown of Focus
    case mindSeedGrowthBonus // Scholar's Robes
    case runeConservation // Chronomancer's Watch
    case habitSeedGrowthBonus // Talisman of the Patient Gardener
    case potionConservation // NEW: Charm of Lasting Joy
}

// Defines the effects of using a consumable item (potions, scrolls).
// FIX: Added custom Codable implementation to handle associated values
enum ConsumableEffect: Hashable, Codable {
    case castSpell(SpellEffect)
    case experienceBurst(skill: SkillCategory, amount: Int)
    case temporaryBuff(BuffType)
    case refreshRandomTask
    case passiveStreakShield
    case instantLevelUp(skill: SkillCategory) // NEW: For Tome of Forgotten Knowledge
    
    // Custom Codable implementation
    enum CodingKeys: CodingKey {
        case type, skill, amount, buffType, spellEffect
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        switch self {
        case .castSpell(let spellEffect):
            try container.encode("castSpell", forKey: .type)
            try container.encode(spellEffect, forKey: .spellEffect)
        case .experienceBurst(let skill, let amount):
            try container.encode("experienceBurst", forKey: .type)
            try container.encode(skill, forKey: .skill)
            try container.encode(amount, forKey: .amount)
        case .temporaryBuff(let buffType):
            try container.encode("temporaryBuff", forKey: .type)
            try container.encode(buffType, forKey: .buffType)
        case .refreshRandomTask:
            try container.encode("refreshRandomTask", forKey: .type)
        case .passiveStreakShield:
            try container.encode("passiveStreakShield", forKey: .type)
        case .instantLevelUp(let skill):
            try container.encode("instantLevelUp", forKey: .type)
            try container.encode(skill, forKey: .skill)
        }
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let type = try container.decode(String.self, forKey: .type)
        switch type {
        case "castSpell":
            let spellEffect = try container.decode(SpellEffect.self, forKey: .spellEffect)
            self = .castSpell(spellEffect)
        case "experienceBurst":
            let skill = try container.decode(SkillCategory.self, forKey: .skill)
            let amount = try container.decode(Int.self, forKey: .amount)
            self = .experienceBurst(skill: skill, amount: amount)
        case "temporaryBuff":
            let buffType = try container.decode(BuffType.self, forKey: .buffType)
            self = .temporaryBuff(buffType)
        case "refreshRandomTask":
            self = .refreshRandomTask
        case "passiveStreakShield":
            self = .passiveStreakShield
        case "instantLevelUp":
            let skill = try container.decode(SkillCategory.self, forKey: .skill)
            self = .instantLevelUp(skill: skill)
        default:
            throw DecodingError.dataCorruptedError(forKey: .type, in: container, debugDescription: "Invalid consumable effect type")
        }
    }
}


// Defines the types of temporary buffs
// FIX: Added custom Codable implementation
enum BuffType: Hashable, Codable {
    case doubleTaskRewardChance(duration: TimeInterval)
    case flowXpBoost(multiplier: Double, duration: TimeInterval)
    case gardenGrowthBoost(multiplier: Double, duration: TimeInterval)
    case financeXpBoost(multiplier: Double, duration: TimeInterval)
    
    // Custom Codable implementation
    enum CodingKeys: CodingKey {
        case type, duration, multiplier
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        switch self {
        case .doubleTaskRewardChance(let duration):
            try container.encode("doubleTaskRewardChance", forKey: .type)
            try container.encode(duration, forKey: .duration)
        case .flowXpBoost(let multiplier, let duration):
            try container.encode("flowXpBoost", forKey: .type)
            try container.encode(multiplier, forKey: .multiplier)
            try container.encode(duration, forKey: .duration)
        case .gardenGrowthBoost(let multiplier, let duration):
            try container.encode("gardenGrowthBoost", forKey: .type)
            try container.encode(multiplier, forKey: .multiplier)
            try container.encode(duration, forKey: .duration)
        case .financeXpBoost(let multiplier, let duration):
            try container.encode("financeXpBoost", forKey: .type)
            try container.encode(multiplier, forKey: .multiplier)
            try container.encode(duration, forKey: .duration)
        }
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let type = try container.decode(String.self, forKey: .type)
        switch type {
        case "doubleTaskRewardChance":
            let duration = try container.decode(TimeInterval.self, forKey: .duration)
            self = .doubleTaskRewardChance(duration: duration)
        case "flowXpBoost":
            let multiplier = try container.decode(Double.self, forKey: .multiplier)
            let duration = try container.decode(TimeInterval.self, forKey: .duration)
            self = .flowXpBoost(multiplier: multiplier, duration: duration)
        case "gardenGrowthBoost":
            let multiplier = try container.decode(Double.self, forKey: .multiplier)
            let duration = try container.decode(TimeInterval.self, forKey: .duration)
            self = .gardenGrowthBoost(multiplier: multiplier, duration: duration)
        case "financeXpBoost":
            let multiplier = try container.decode(Double.self, forKey: .multiplier)
            let duration = try container.decode(TimeInterval.self, forKey: .duration)
            self = .financeXpBoost(multiplier: multiplier, duration: duration)
        default:
            throw DecodingError.dataCorruptedError(forKey: .type, in: container, debugDescription: "Invalid buff type")
        }
    }
}


// Defines the different rarities for items, seeds, etc.
enum Rarity: String, Codable { // Added Codable
    case common = "Common", rare = "Rare", epic = "Epic"
    var color: Color {
        switch self {
        case .common: return .green
        case .rare: return .blue
        case .epic: return .purple
        }
    }
}

// Defines a recipe for the crafting system.
struct Recipe: Identifiable {
    var id = UUID()
    let craftedItem: Item
    let requiredMaterials: [Item: Int]
    let requiredGold: Int
}

// MARK: - Quest System Models
enum QuestType {
    case milestone(category: SkillCategory, count: Int)
    case streak(category: SkillCategory, days: Int)
    case exploration(categories: [SkillCategory])
}

// FIX: Added custom Codable implementation
enum LootReward: Identifiable, Hashable, Codable {
    var id: UUID { UUID() }
    case gold(Int)
    case habitSeed(HabitSeed)
    case item(Item, quantity: Int)
    case rune(Int)
    case cropSeed(Crop, quantity: Int) // NEW
    case treeSapling(Tree, quantity: Int) // NEW
    
    // Custom Codable implementation
    enum CodingKeys: CodingKey {
        case type, amount, seed, item, quantity, crop, tree
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        switch self {
        case .gold(let amount):
            try container.encode("gold", forKey: .type)
            try container.encode(amount, forKey: .amount)
        case .habitSeed(let seed):
            try container.encode("habitSeed", forKey: .type)
            try container.encode(seed, forKey: .seed)
        case .item(let item, let quantity):
            try container.encode("item", forKey: .type)
            try container.encode(item, forKey: .item)
            try container.encode(quantity, forKey: .quantity)
        case .rune(let amount):
            try container.encode("rune", forKey: .type)
            try container.encode(amount, forKey: .amount)
        case .cropSeed(let crop, let quantity):
            try container.encode("cropSeed", forKey: .type)
            try container.encode(crop, forKey: .crop)
            try container.encode(quantity, forKey: .quantity)
        case .treeSapling(let tree, let quantity):
            try container.encode("treeSapling", forKey: .type)
            try container.encode(tree, forKey: .tree)
            try container.encode(quantity, forKey: .quantity)
        }
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let type = try container.decode(String.self, forKey: .type)
        switch type {
        case "gold":
            let amount = try container.decode(Int.self, forKey: .amount)
            self = .gold(amount)
        case "habitSeed":
            let seed = try container.decode(HabitSeed.self, forKey: .seed)
            self = .habitSeed(seed)
        case "item":
            let item = try container.decode(Item.self, forKey: .item)
            let quantity = try container.decode(Int.self, forKey: .quantity)
            self = .item(item, quantity: quantity)
        case "rune":
            let amount = try container.decode(Int.self, forKey: .amount)
            self = .rune(amount)
        case "cropSeed":
            let crop = try container.decode(Crop.self, forKey: .crop)
            let quantity = try container.decode(Int.self, forKey: .quantity)
            self = .cropSeed(crop, quantity: quantity)
        case "treeSapling":
            let tree = try container.decode(Tree.self, forKey: .tree)
            let quantity = try container.decode(Int.self, forKey: .quantity)
            self = .treeSapling(tree, quantity: quantity)
        default:
            throw DecodingError.dataCorruptedError(forKey: .type, in: container, debugDescription: "Invalid loot reward type")
        }
    }
}


struct Quest: Identifiable {
    var id = UUID()
    let title: String
    let description: String
    let type: QuestType
    let rewards: [LootReward]
    
    var progress: Int = 0
    var lastProgressDate: Date? = nil
    var status: QuestStatus = .available
    
    var objectiveDescription: String {
        switch type {
        case .milestone(let category, let count):
            return "Complete \(count) \(category.rawValue.capitalized) tasks."
        case .streak(let category, let days):
            return "Complete a \(category.rawValue.capitalized) task for \(days) days in a row."
        case .exploration:
            return "Complete a task from every skill category."
        }
    }
}

enum QuestStatus {
    case available, active, completed
}


// MARK: - Habit Seed Models
// FIX: Added custom Codable implementation
enum HabitSeedReward: Codable {
    case permanentStatBoost(skill: SkillCategory, multiplier: Double)
    case resource(name: String, amount: Int)
    case experienceBurst(skill: SkillCategory, amount: Int)
    case temporaryBuff(name: String, description: String, duration: TimeInterval)
    case gold(Int)
    
    // Custom Codable implementation
    enum CodingKeys: CodingKey {
        case type, skill, multiplier, name, amount, description, duration
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        switch self {
        case .permanentStatBoost(let skill, let multiplier):
            try container.encode("permanentStatBoost", forKey: .type)
            try container.encode(skill, forKey: .skill)
            try container.encode(multiplier, forKey: .multiplier)
        case .resource(let name, let amount):
            try container.encode("resource", forKey: .type)
            try container.encode(name, forKey: .name)
            try container.encode(amount, forKey: .amount)
        case .experienceBurst(let skill, let amount):
            try container.encode("experienceBurst", forKey: .type)
            try container.encode(skill, forKey: .skill)
            try container.encode(amount, forKey: .amount)
        case .temporaryBuff(let name, let description, let duration):
            try container.encode("temporaryBuff", forKey: .type)
            try container.encode(name, forKey: .name)
            try container.encode(description, forKey: .description)
            try container.encode(duration, forKey: .duration)
        case .gold(let amount):
            try container.encode("gold", forKey: .type)
            try container.encode(amount, forKey: .amount)
        }
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let type = try container.decode(String.self, forKey: .type)
        switch type {
        case "permanentStatBoost":
            let skill = try container.decode(SkillCategory.self, forKey: .skill)
            let multiplier = try container.decode(Double.self, forKey: .multiplier)
            self = .permanentStatBoost(skill: skill, multiplier: multiplier)
        case "resource":
            let name = try container.decode(String.self, forKey: .name)
            let amount = try container.decode(Int.self, forKey: .amount)
            self = .resource(name: name, amount: amount)
        case "experienceBurst":
            let skill = try container.decode(SkillCategory.self, forKey: .skill)
            let amount = try container.decode(Int.self, forKey: .amount)
            self = .experienceBurst(skill: skill, amount: amount)
        case "temporaryBuff":
            let name = try container.decode(String.self, forKey: .name)
            let description = try container.decode(String.self, forKey: .description)
            let duration = try container.decode(TimeInterval.self, forKey: .duration)
            self = .temporaryBuff(name: name, description: description, duration: duration)
        case "gold":
            let amount = try container.decode(Int.self, forKey: .amount)
            self = .gold(amount)
        default:
            throw DecodingError.dataCorruptedError(forKey: .type, in: container, debugDescription: "Invalid habit seed reward type")
        }
    }
}


// FIX: Added Codable conformance
struct HabitSeed: Identifiable, Hashable, Codable {
    func hash(into hasher: inout Hasher) { hasher.combine(id) }
    static func == (lhs: HabitSeed, rhs: HabitSeed) -> Bool { lhs.id == rhs.id }
    
    var id = UUID()
    let name: String
    let description: String
    let associatedSkill: SkillCategory
    let rarity: Rarity
    let growTime: TimeInterval
    let reward: HabitSeedReward
    var icon: String {
        switch associatedSkill {
        case .strength: return "flame.fill"
        case .mind: return "brain.head.profile"
        case .joy: return "face.smiling.fill"
        case .vitality: return "heart.fill"
        case .awareness: return "eye.fill"
        case .flow: return "wind"
        case .finance: return "dollarsign.circle.fill"
        default: return "sparkles.square.filled.on.square"
        }
    }
}

struct PlantedHabit: Identifiable, Codable { // Codable for saving
    var id = UUID()
    let seed: HabitSeed
    var plantedAt: Date
}

// MARK: - NEW: Crop & Tree Models for Sanctuary
struct Crop: Identifiable, Hashable, Codable { // Codable for saving
    var id = UUID()
    let name: String
    let description: String
    let growTime: TimeInterval
    let yield: Item // The material this crop produces
    let yieldAmount: Int
    let icon: String
}

struct PlantedCrop: Identifiable, Codable { // Codable for saving
    var id = UUID()
    let crop: Crop
    var plantedAt: Date
}

struct Tree: Identifiable, Hashable, Codable { // Codable for saving
    var id = UUID()
    let name: String
    let description: String
    let growTime: TimeInterval
    let tendingCategory: SkillCategory // Which task category helps it grow
    let finalReward: [LootReward]
    let icon: String
}

struct PlantedTree: Identifiable, Codable { // Codable for saving
    var id = UUID()
    let tree: Tree
    var plantedAt: Date
    var lastTended: Date?
}

// MARK: - NEW: Sanctuary Guild Models
// **MODIFIED**: Added Alchemist role
enum GuildRole: String, Codable, CaseIterable {
    case forager = "Forager"
    case gardener = "Gardener"
    case groveKeeper = "Grove Keeper"
    case alchemist = "Alchemist"
}

// *** NEW: Guild Member Specializations ***
enum GuildSpecialization: String, Codable, CaseIterable, Identifiable {
    var id: String { rawValue }
    case botanist = "Botanist"
    case transmuter = "Transmuter"
    case elixirMaster = "Elixir Master"

    var description: String {
        switch self {
        case .botanist:
            return "Specializes in rare plant cultivation. (10% chance for double crop yield)"
        case .transmuter:
            return "Excels at altering materials. (+15% chance to transmute materials)"
        case .elixirMaster:
            return "Brews potions with exceptional potency. (Chance to create 'Potent' potions)"
        }
    }
}


// **MODIFIED**: This now represents a unique, hired individual
struct SanctuaryGuildMember: Identifiable, Codable, Hashable {
    var id = UUID() // Use var to allow modification when creating a new hire
    let name: String
    let role: GuildRole
    var xp: Int = 0 // NEW: XP system for members
    var specialization: GuildSpecialization? = nil // NEW: Member specialization
    var isOnExpedition: Bool = false // NEW: For expedition system

    // **NEW**: Computed property for level based on XP.
    // This is a simple linear progression for demonstration.
    var level: Int {
        return 1 + (xp / 100)
    }
    
    // **MODIFIED**: Descriptions are now instance methods
    var description: String {
        switch role {
        case .forager: return "Passively finds seeds and materials over time."
        case .gardener: return "Automatically harvests ready plants from the Garden and Greenhouse."
        case .groveKeeper: return "Automatically tends to saplings in the Grove, boosting their growth."
        case .alchemist: return "Periodically transmutes materials or brews simple potions."
        }
    }
    
    // **MODIFIED**: Effect descriptions are now instance methods
    func effectDescription(for level: Int) -> String {
        let nextLevel = level > 0 ? level : 1
        switch role {
        case .forager: return "Finds an item every \(Int(3600 / Double(nextLevel))) seconds."
        case .gardener: return "Harvests have a \(nextLevel * 5)% chance to yield extra materials."
        case .groveKeeper: return "Provides a passive \(nextLevel * 5)% growth speed bonus to all saplings."
        case .alchemist:
            var baseEffect = "Every hour, has a \(nextLevel * 2)% chance to create a potion or transmute a material."
            if let spec = specialization {
                switch spec {
                case .transmuter: baseEffect += "\n(+15% Transmute Chance)"
                case .elixirMaster: baseEffect += "\n(Can create Potent potions)"
                default: break
                }
            }
            return baseEffect
        }
    }
    
    // **MODIFIED**: Upgrade cost is now an instance method
    func upgradeCost() -> Int {
        return 500 * Int(pow(2.0, Double(self.level))) // Use the computed level property
    }
}


// To show the user what they earned while away
struct PassiveGenerationReport {
    var itemsFound: [LootReward] = []
    var plantsHarvested: Int = 0
    var treesTended: Int = 0
    var alchemyCreations: [LootReward] = [] // NEW
    
    var isEmpty: Bool {
        itemsFound.isEmpty && plantsHarvested == 0 && treesTended == 0 && alchemyCreations.isEmpty
    }
}

// MARK: - *** NEW: Expedition Models ***

enum ExpeditionDifficulty: String, Codable, CaseIterable {
    case easy, medium, hard
}

enum ExpeditionSuccessLevel: String, Codable {
    case failure, partialSuccess, success, perfectSuccess
}

struct Expedition: Identifiable, Codable {
    var id = UUID()
    let name: String
    let location: String
    let description: String
    let duration: TimeInterval
    let difficulty: ExpeditionDifficulty
    let minMembers: Int
    let maxMembers: Int
    let requiredRoles: [GuildRole]?
    let lootTable: [LootReward]
    let xpReward: Int
}

struct ActiveExpedition: Identifiable, Codable {
    var id = UUID()
    let expeditionId: UUID
    var partyMemberIds: [UUID]
    let startTime: Date
    var endTime: Date {
        startTime.addingTimeInterval(duration)
    }
    let duration: TimeInterval
}

struct ExpeditionReport: Identifiable {
    var id = UUID()
    let expeditionName: String
    let partyNames: [String]
    var log: [String]
    var rewards: [LootReward]
    let successLevel: ExpeditionSuccessLevel
    let dateCompleted: Date = Date()
}


// MARK: - *** NEW: Sanctuary Landmark Models ***
enum PermanentBonus: String, Codable {
    case xpBoost
    case newDailyQuest
    case buffDurationIncrease
    
    var description: String {
        switch self {
        case .xpBoost: return "+1% XP from all sources"
        case .newDailyQuest: return "Unlocks a new Daily Sanctuary Quest"
        case .buffDurationIncrease: return "All positive buffs last 10% longer"
        }
    }
}

struct LandmarkStage: Identifiable, Codable {
    var id = UUID()
    let stage: Int
    let description: String
    let requiredMaterials: [Item: Int]
    let requiredGold: Int
    let reward: PermanentBonus
}

struct SanctuaryLandmark: Identifiable, Codable {
    var id = UUID()
    let name: String
    let description: String
    let stages: [LandmarkStage]
}


// MARK: - Spell System Models
struct Spell: Identifiable, Equatable {
    var id = UUID()
    let name: String
    let description: String
    let requiredLevel: Int
    let runeCost: Int
    let effect: SpellEffect
}

// FIX: Added Codable conformance
enum SpellEffect: Hashable, Codable {
    case doubleXP // For one task
    case doubleGold // For a duration
}

// MARK: - Other Models
struct ActivityEntry: Identifiable { var id = UUID(); let description: String; let date: Date }

// MARK: - NEW: Obsidian Gymnasium Models
struct Statue: Identifiable, Codable {
    var id = UUID()
    let name: String
    let description: String
    let requiredWillpower: Int
    var currentWillpower: Int = 0
    let reward: PermanentBonus
    
    var progress: Double {
        return Double(currentWillpower) / Double(requiredWillpower)
    }
    
    var isComplete: Bool {
        return currentWillpower >= requiredWillpower
    }
}


// MARK: - Helper Views
struct SkillDetailView: View {
    let skillName: String
    let progress: Double
    let level: Int
    let completedTasks: [String: Int]

    var body: some View {
        VStack(spacing: 20) {
            Text("\(skillName) - Level \(level)")
                .font(.largeTitle).bold()
            ProgressView(value: progress)
                .progressViewStyle(LinearProgressViewStyle(tint: .purple))
                .scaleEffect(x: 1, y: 2, anchor: .center)
            Text("\(Int(progress * 100)) / 100 XP")
            List {
                Section(header: Text("Completed Tasks")) {
                    if completedTasks.isEmpty {
                        Text("No tasks completed for this skill yet.")
                    } else {
                        ForEach(completedTasks.sorted(by: >), id: \.key) { key, value in
                            HStack { Text(key); Spacer(); Text("\(value) time(s)") }
                        }
                    }
                }
            }
        }
        .padding()
        .navigationTitle(skillName)
    }
}

struct CharacterView: View {
    var body: some View {
        VStack {
            Image(systemName: "person.fill")
                .resizable().scaledToFit().frame(width: 100, height: 100)
                .padding().background(Color.purple.opacity(0.2)).clipShape(Circle())
            Text("Thoedore").font(.headline)
        }
    }
}

// MARK: - DashboardView
struct DashboardView: View {
    // MARK: - State Properties
    
    // Player Stats
    @State private var playerLevel: Int = 1
    @State private var currency: Int = 500
    @State private var runes: Int = 5
    @State private var xpStrength: Int = 0; @State private var levelStrength = 1
    @State private var xpMind: Int = 0; @State private var levelMind = 1
    @State private var xpJoy: Int = 0; @State private var levelJoy = 1
    @State private var xpVitality: Int = 0; @State private var levelVitality = 1
    @State private var xpAwareness: Int = 0; @State private var levelAwareness = 1
    @State private var xpFlow: Int = 0; @State private var levelFlow = 1
    @State private var xpFinance: Int = 0; @State private var levelFinance = 1
    @State private var xpOther: Int = 0; @State private var levelOther = 1
    
    // Task & Quest State
    @State private var tasks: [TaskItem] = []
    @State private var quests: [Quest] = []
    // BUG FIX: This is the master list for all completed tasks.
    @State private var completedTasksHistory: [ActivityEntry] = []
    @State private var completedStrengthTasks: [String: Int] = [:]; @State private var completedMindTasks: [String: Int] = [:]
    @State private var completedJoyTasks: [String: Int] = [:]; @State private var completedVitalityTasks: [String: Int] = [:]
    @State private var completedAwarenessTasks: [String: Int] = [:]; @State private var completedFlowTasks: [String: Int] = [:]
    @State private var completedFinanceTasks: [String: Int] = [:]; @State private var completedOtherTasks: [String: Int] = [:]
    
    // NEW: State for custom tasks
    @State private var customTasks: [CustomTask] = []


    // Item & Inventory State
    @State private var inventory: [Item: Int] = [:]
    @State private var equippedGear: [EquipmentSlot: Item] = [:]
    
    // Passive System State
    @State private var habitSeeds: [HabitSeed: Int] = [:]
    @State private var plantedHabits: [PlantedHabit] = []
    @State private var permanentStrengthBonus: Double = 1.0
    @State private var resources: [String: Int] = [:]
    
    // NEW: Sanctuary State
    @State private var cropSeeds: [Crop: Int] = [:]
    @State private var plantedCrops: [PlantedCrop] = []
    @State private var treeSaplings: [Tree: Int] = [:]
    @State private var plantedTrees: [PlantedTree] = []
    
    // **MODIFIED**: This now holds all hired individuals
    @State private var guildMembers: [SanctuaryGuildMember] = []
    @State private var lastPassiveCheck: Date?
    @State private var showPassiveReportPopup = false
    @State private var lastPassiveReport: PassiveGenerationReport?
    
    // *** NEW: Expedition State ***
    @State private var activeExpeditions: [ActiveExpedition] = []
    @State private var expeditionReports: [ExpeditionReport] = []
    @State private var showExpeditionReportPopup = false
    @State private var lastExpeditionReport: ExpeditionReport?
    
    // *** NEW: Landmark State ***
    @State private var sanctuaryLandmark: SanctuaryLandmark?
    @State private var landmarkCurrentStage: Int = 0
    @State private var landmarkAppliedBonuses: Set<PermanentBonus> = []
    @State private var landmarkContributedMaterials: [Item: Int] = [:]
    @State private var landmarkContributedGold: Int = 0
    
    // NEW: Obsidian Gymnasium State
    @State private var willpower: Int = 0
    @State private var currentStatue: Statue?
    
    // Spell System State
    @State private var unlockedSpells: [Spell] = []
    
    // Buff State
    @State private var activeBuffs: [SpellEffect: Date] = [:]
    @State private var isDoubleXpNextTask: Bool = false
    
    // UI State
    @State private var selectedTopTab: String = "Character"
    @State private var selectedTab: String = "Daily Tasks"
    @State private var now = Date()
    @State private var showLevelUpBanner = false; @State private var leveledSkillName = ""; @State private var leveledSkillLevel = 1
    @State private var showGoldPop: Bool = false; @State private var lastGoldAmount: Int = 0
    @State private var showNewSeedBanner: Bool = false; @State private var lastEarnedSeedName: String = ""
    @State private var showDailyRewardBanner: Bool = false; @State private var lastDailyRewards: [LootReward] = [] // UPDATED
    @State private var showQuestRewardPopup: Bool = false
    @State private var lastQuestRewards: [LootReward] = []
    @State private var showItemDropBanner: Bool = false
    @State private var lastDroppedItemName: String = ""
    @State private var showEquipmentSheet: Bool = false
    @State private var showConsumableRewardBanner: Bool = false
    @State private var lastConsumableRewardText: String = ""
    @State private var showChestRewardPopup: Bool = false
    @State private var lastChestRewards: [LootReward] = []
    
    // NEW: State for presenting the custom task sheets
    @State private var showingAddTaskSheet = false
    @State private var showingManageTasksSheet = false
    
    // NEW: HealthKit Manager and UI State
    @StateObject private var healthKitManager = HealthKitManager()
    @State private var healthSyncMessage: String? = nil
    @State private var isSyncingHealthData = false

    
    // MARK: - Master Data Lists & Game Properties
    
    private let maxPlantedHabits = 6
    private let maxPlantedCrops = 8
    private let maxPlantedTrees = 3
    
    @State private var masterItemList: [Item] = []
    @State private var masterRecipeList: [Recipe] = []
    
    // NEW: Master lists for Sanctuary items
    @State private var masterCropList: [Crop] = []
    @State private var masterTreeList: [Tree] = []
    @State private var masterExpeditionList: [Expedition] = [] // NEW
    @State private var masterStatueList: [Statue] = [] // NEW
    
    // **MODIFIED**: This list now serves as a template for hiring new members
    @State private var masterGuildList: [SanctuaryGuildMember] = []
    
    let topTabs = ["Character", "Sanctuary", "Friends", "Dungeons", "Raids"] // Renamed "Passive" to "Sanctuary"
    
    let masterSpellList: [Spell] = [
        Spell(name: "Surge of Power", description: "Your next completed task grants double XP.", requiredLevel: 2, runeCost: 1, effect: .doubleXP),
        Spell(name: "Midas Touch", description: "For 10 minutes, all tasks grant double gold.", requiredLevel: 3, runeCost: 2, effect: .doubleGold)
    ]
    
    let masterHabitSeedList: [HabitSeed] = [
        HabitSeed(name: "Seed of Discipline", description: "Consistency in strength builds a foundation of discipline.", associatedSkill: .strength, rarity: .rare, growTime: 30.0, reward: .permanentStatBoost(skill: .strength, multiplier: 0.05)),
        HabitSeed(name: "Seed of Clarity", description: "A focused mind can see through any illusion.", associatedSkill: .mind, rarity: .rare, growTime: 30.0, reward: .resource(name: "Focused Essence", amount: 1)),
        HabitSeed(name: "Seed of Vigor", description: "Caring for the body yields boundless energy.", associatedSkill: .vitality, rarity: .common, growTime: 30.0, reward: .temporaryBuff(name: "Well-Rested", description: "+10% XP Gain for 1 hour", duration: 3600)),
        HabitSeed(name: "Seed of Serenity", description: "Joy cultivated daily blossoms into lasting peace.", associatedSkill: .joy, rarity: .common, growTime: 30.0, reward: .experienceBurst(skill: .joy, amount: 200)),
        HabitSeed(name: "Seed of Insight", description: "Awareness of the self reveals hidden truths.", associatedSkill: .awareness, rarity: .rare, growTime: 30.0, reward: .resource(name: "Dream Shard", amount: 1)),
        HabitSeed(name: "Seed of Inspiration", description: "Moments of flow can spark brilliant ideas.", associatedSkill: .flow, rarity: .epic, growTime: 30.0, reward: .temporaryBuff(name: "Inspired", description: "+20% Gold Gain for 30 mins", duration: 1800)),
        HabitSeed(name: "Seed of Prosperity", description: "Financial diligence leads to future abundance.", associatedSkill: .finance, rarity: .common, growTime: 30.0, reward: .gold(500)),
        HabitSeed(name: "Seed of Order", description: "Tidying your space also tidies your mind.", associatedSkill: .other, rarity: .common, growTime: 30.0, reward: .experienceBurst(skill: .other, amount: 150))
    ]
    
    // UPDATED: Added new tasks for workouts and mindfulness
    static let strengthTasks: [TaskItem] = [TaskItem(name: "Run 3 miles", xp: 50, category: .strength), TaskItem(name: "Complete a 30 min workout", xp: 40, category: .strength)]
    static let mindTasks: [TaskItem] = [TaskItem(name: "Meditate 10 mins", xp: 20, category: .mind), TaskItem(name: "Read 20 pages", xp: 15, category: .mind)]
    static let joyTasks: [TaskItem] = [TaskItem(name: "Talk to a friend", xp: 15, category: .joy), TaskItem(name: "Listen to music", xp: 10, category: .joy)]
    static let vitalityTasks: [TaskItem] = [TaskItem(name: "Stretch for 15 mins", xp: 20, category: .vitality), TaskItem(name: "Get 8 hours sleep", xp: 40, category: .vitality)]
    static let awarenessTasks: [TaskItem] = [TaskItem(name: "Mindful breathing", xp: 15, category: .awareness), TaskItem(name: "Journal thoughts", xp: 25, category: .awareness)]
    static let flowTasks: [TaskItem] = [TaskItem(name: "Work on hobby", xp: 30, category: .flow), TaskItem(name: "Deep work session", xp: 50, category: .flow)]
    static let financeTasks: [TaskItem] = [TaskItem(name: "Track spending", xp: 20, category: .finance), TaskItem(name: "Review budget", xp: 15, category: .finance)]
    static let otherTasks: [TaskItem] = [TaskItem(name: "Clean workspace", xp: 15, category: .other), TaskItem(name: "Plan tomorrow", xp: 20, category: .other)]

    // MODIFIED: This function now accepts the player's custom tasks and mixes them in.
    static func generateNewDailyTasks(level: Int, customTasks: [CustomTask]) -> [TaskItem] {
        var newTasks: [TaskItem] = []
        
        // --- Add standard tasks ---
        if let task = strengthTasks.randomElement() { newTasks.append(task) }
        if let task = mindTasks.randomElement() { newTasks.append(task) }
        if let task = joyTasks.randomElement() { newTasks.append(task) }
        if let task = vitalityTasks.randomElement() { newTasks.append(task) }
        // Only add up to 4 standard tasks to make room for custom ones
        
        // --- Add custom tasks ---
        // Add up to 2 of the player's custom tasks to the daily list.
        let customTaskCount = min(customTasks.count, 2)
        if !customTasks.isEmpty {
            // Shuffle the custom tasks and take a few for today.
            for customTask in customTasks.shuffled().prefix(customTaskCount) {
                // Convert the stored CustomTask into a usable TaskItem for the session.
                let taskItem = TaskItem(name: customTask.name, xp: customTask.difficulty.xp, category: customTask.category)
                newTasks.append(taskItem)
            }
        }
        
        // If there are no tasks at all (e.g., new player with no custom tasks), add some defaults.
        if newTasks.isEmpty {
             if let task = awarenessTasks.randomElement() { newTasks.append(task) }
             if let task = flowTasks.randomElement() { newTasks.append(task) }
             if let task = financeTasks.randomElement() { newTasks.append(task) }
             if let task = otherTasks.randomElement() { newTasks.append(task) }
        }
        
        return newTasks.shuffled()
    }
    
    // MARK: - Init & onAppear
    
    // MODIFIED: init is now empty. Task generation is moved to onAppear.
    init() { }
    
    // MARK: - Body
    var body: some View {
        ZStack {
            NavigationView {
                VStack(spacing: 0) {
                    topTabsView
                    if selectedTopTab == "Character" {
                        characterAndQuestsView
                    } else {
                        otherTopTabsView
                    }
                }
                .ignoresSafeArea(edges: [.bottom])
                .navigationBarHidden(true)
            }
            .navigationViewStyle(StackNavigationViewStyle())
            bannerOverlay
        }
        .onAppear {
            // Request HealthKit authorization when the view appears.
            healthKitManager.requestAuthorization { authorized in
                if !authorized {
                    // Handle the case where the user denies permission.
                    // You might want to show an alert or disable the sync button.
                    healthSyncMessage = "Health App permission denied."
                }
            }
            
            if tasks.isEmpty {
                loadCustomTasks()
                tasks = Self.generateNewDailyTasks(level: playerLevel, customTasks: customTasks)
            }
            if masterItemList.isEmpty {
                setupGameData()
                loadGuildData() // Load guild state
                loadLandmarkData() // Load landmark state
                loadExpeditionData() // NEW: Load expedition state
                loadGymnasiumData() // NEW: Load gymnasium state
            }
            unlockNewSpellsIfNeeded()
            
            // Calculate passive generation since last check
            calculatePassiveGeneration()
        }
        .onReceive(Timer.publish(every: 1, on: .main, in: .common).autoconnect()) { date in
            self.now = date
            cleanupExpiredBuffs()
            checkCompletedExpeditions() // NEW
        }
        .sheet(isPresented: $showQuestRewardPopup) { questRewardPopup }
        .sheet(isPresented: $showEquipmentSheet) { characterEquipmentSheet }
        .sheet(isPresented: $showChestRewardPopup) { chestRewardPopup }
        .sheet(isPresented: $showPassiveReportPopup) { passiveReportPopup }
        .sheet(isPresented: $showExpeditionReportPopup) { expeditionReportPopup } // NEW
        // NEW: Sheets for adding and managing custom tasks
        .sheet(isPresented: $showingAddTaskSheet) {
            AddTaskView(customTasks: $customTasks)
        }
        .sheet(isPresented: $showingManageTasksSheet) {
            ManageTasksView(customTasks: $customTasks)
        }
    }
    
    // MARK: - Main UI Views
    
    private var topTabsView: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 16) {
                ForEach(topTabs, id: \.self) { tab in
                    Button(action: { selectedTopTab = tab }) {
                        Text(tab)
                            .fontWeight(selectedTopTab == tab ? .bold : .regular)
                            .padding(.vertical, 8).padding(.horizontal, 16)
                            .background(selectedTopTab == tab ? Color.purple : Color.gray.opacity(0.2))
                            .foregroundColor(selectedTopTab == tab ? .white : .primary)
                            .cornerRadius(10)
                    }
                }
            }
            .padding(.horizontal)
        }
        .padding(.vertical, 10)
        .background(Color(.systemGray6))
    }
    
    @ViewBuilder
    private var characterAndQuestsView: some View {
        VStack(spacing: 0) {
            characterSkillsArea.frame(height: 220)
            activeBuffsView()
            Divider()

            TabView(selection: $selectedTab) {
                dailyQuestsView
                    .tabItem {
                        Label("Daily Tasks", systemImage: "list.bullet.clipboard")
                    }
                    .tag("Daily Tasks")

                questsView
                    .tabItem {
                        Label("Quests", systemImage: "scroll.fill")
                    }
                    .tag("Quests")

                inventoryView
                    .tabItem {
                        Label("Inventory", systemImage: "backpack.fill")
                    }
                    .tag("Inventory")

                spellbookView
                    .tabItem {
                        Label("Spellbook", systemImage: "book.closed.fill")
                    }
                    .tag("Spellbook")

                craftingView
                    .tabItem {
                        Label("Crafting", systemImage: "hammer.fill")
                    }
                    .tag("Crafting")
                
                storeView
                    .tabItem {
                        Label("Store", systemImage: "cart.fill")
                    }
                    .tag("Store")
            }
        }
    }

    @ViewBuilder
    private var otherTopTabsView: some View {
        VStack {
            switch selectedTopTab {
            // **MODIFIED**: Pass handlers to the GuildHallView
            case "Sanctuary": sanctuaryView
            case "Friends": Text("Friends Coming Soon").frame(maxWidth: .infinity, maxHeight: .infinity)
            case "Dungeons": Text("Dungeons Coming Soon").frame(maxWidth: .infinity, maxHeight: .infinity)
            case "Raids": Text("Raids Coming Soon").frame(maxWidth: .infinity, maxHeight: .infinity)
            default: Text("Coming Soon").frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
    }
    
    private var characterSkillsArea: some View {
        HStack(alignment: .center, spacing: 16) {
            VStack(spacing: 20) {
                skillNavLink(skill: "Strength", icon: "figure.strengthtraining.traditional", xp: xpStrength, level: levelStrength, tasks: completedStrengthTasks)
                skillNavLink(skill: "Mind", icon: "brain.head.profile", xp: xpMind, level: levelMind, tasks: completedMindTasks)
                skillNavLink(skill: "Joy", icon: "face.smiling", xp: xpJoy, level: levelJoy, tasks: completedJoyTasks)
            }
            VStack {
                Button(action: { showEquipmentSheet = true }) {
                    CharacterView()
                }
                .buttonStyle(.plain)
            }
            .frame(maxWidth: .infinity)
            VStack(spacing: 20) {
                skillNavLink(skill: "Vitality", icon: "bolt.heart", xp: xpVitality, level: levelVitality, tasks: completedVitalityTasks)
                skillNavLink(skill: "Awareness", icon: "eye", xp: xpAwareness, level: levelAwareness, tasks: completedAwarenessTasks)
                skillNavLink(skill: "Flow", icon: "wind", xp: xpFlow, level: levelFlow, tasks: completedFlowTasks)
            }
        }
        .padding()
    }
    
    private func skillNavLink(skill: String, icon: String, xp: Int, level: Int, tasks: [String: Int]) -> some View {
        NavigationLink(destination: SkillDetailView(skillName: skill, progress: Double(xp) / 100.0, level: level, completedTasks: tasks)) {
            boxedSkillIcon(name: icon, progress: Double(xp) / 100.0)
        }
    }
    
    @ViewBuilder
    private func boxedSkillIcon(name: String, progress: Double) -> some View {
        ZStack {
            Circle().stroke(lineWidth: 5.0).opacity(0.3).foregroundColor(Color.purple)
            Circle().trim(from: 0.0, to: CGFloat(min(progress, 1.0)))
                .stroke(style: StrokeStyle(lineWidth: 5.0, lineCap: .round, lineJoin: .round))
                .foregroundColor(Color.purple).rotationEffect(Angle(degrees: 270.0))
            Image(systemName: name).font(.title2).foregroundColor(.purple)
        }
        .frame(width: 50, height: 50)
    }
    
    private var dailyQuestsView: some View {
        VStack {
            // NEW: Health Sync Button and Status
            healthSyncView
            
            if tasks.allSatisfy({ $0.isCompleted }) {
                VStack(spacing: 20) {
                    Spacer()
                    Text("All Habits Honored for Today!").font(.title2).bold().multilineTextAlignment(.center)
                    Text("Your consistency has been rewarded.").foregroundColor(.secondary)
                    Button(action: {
                        grantDailyCompletionRewards()
                        playerLevel += 1
                        unlockNewSpellsIfNeeded()
                        // MODIFIED: Regenerate tasks including custom ones.
                        tasks = Self.generateNewDailyTasks(level: playerLevel, customTasks: customTasks)
                    }) {
                        Text("Begin a New Day").padding().background(Color.green).foregroundColor(.white).cornerRadius(10)
                    }
                    Spacer()
                }
                .padding()
            } else {
                ScrollView {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 120))], spacing: 16) {
                        ForEach(tasks.filter { !$0.isCompleted }) { task in
                            taskBubble(task: task)
                        }
                    }
                    .padding()
                }
            }
        }
        .navigationTitle("Daily Habits")
        // NEW: Toolbar for adding and managing custom tasks.
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                HStack(spacing: 16) {
                    Button {
                        showingManageTasksSheet = true
                    } label: {
                        Label("Manage Tasks", systemImage: "list.bullet.indent")
                    }

                    Button {
                        showingAddTaskSheet = true
                    } label: {
                        Label("Add Task", systemImage: "plus")
                    }
                }
            }
        }
    }
    
    // NEW: A view for the health sync button and status message.
    private var healthSyncView: some View {
        VStack {
            Button(action: syncHealthData) {
                HStack {
                    Image(systemName: "arrow.triangle.2.circlepath.circle")
                    Text("Sync Health Data")
                }
                .font(.headline)
                .padding()
                .frame(maxWidth: .infinity)
                .background(isSyncingHealthData ? Color.gray : Color.blue)
                .foregroundColor(.white)
                .cornerRadius(10)
            }
            .disabled(isSyncingHealthData)
            .padding(.horizontal)
            
            if let message = healthSyncMessage {
                Text(message)
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .padding(.top, 4)
                    .onAppear {
                        // Message disappears after a few seconds
                        DispatchQueue.main.asyncAfter(deadline: .now() + 4) {
                            healthSyncMessage = nil
                        }
                    }
            }
        }
        .padding(.vertical, 10)
    }
    
    private func taskBubble(task: TaskItem) -> some View {
        Button(action: { handleTaskCompletion(task: task) }) {
            VStack {
                Text(task.name).font(.headline).fixedSize(horizontal: false, vertical: true)
                Spacer()
                Text("+\(task.xp) XP").font(.caption).foregroundColor(.secondary)
            }
            .padding().frame(minHeight: 100)
            .background(task.isCompleted ? Color.gray.opacity(0.3) : Color.yellow.opacity(0.2))
            .cornerRadius(15)
        }
        .buttonStyle(PlainButtonStyle())
        .disabled(task.isCompleted)
    }

    // MARK: - Quest Board View
    private var questsView: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                Text("Bulletin Board").font(.largeTitle).bold().padding([.horizontal, .top])
                
                Section(header: Text("Active Quests").font(.title2).bold().padding(.horizontal)) {
                    let activeQuests = quests.filter { $0.status == .active }
                    if activeQuests.isEmpty {
                        Text("Accept a quest from the board below.").padding().frame(maxWidth: .infinity).background(Color.gray.opacity(0.1)).cornerRadius(10).padding(.horizontal)
                    } else {
                        ForEach(activeQuests) { quest in questCardView(quest: quest) }
                    }
                }
                
                Section(header: Text("Available Quests").font(.title2).bold().padding(.horizontal)) {
                    let availableQuests = quests.filter { $0.status == .available }
                    ForEach(availableQuests) { quest in questCardView(quest: quest) }
                }
            }
            .padding(.vertical)
        }
    }
    
    @ViewBuilder
    private func questCardView(quest: Quest) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(quest.title).font(.headline).bold()
            Text(quest.description).font(.caption).italic().foregroundColor(.secondary)
            Divider()
            
            VStack(alignment: .leading, spacing: 4) {
                Text("Objective:").font(.caption).bold()
                Text(quest.objectiveDescription).font(.caption)
            }
            
            if quest.status == .active {
                let progress = questProgress(for: quest)
                ProgressView(value: progress.current, total: progress.total).progressViewStyle(LinearProgressViewStyle(tint: .blue))
                Text("\(Int(progress.current)) / \(Int(progress.total))").font(.caption)
            }
            
            VStack(alignment: .leading, spacing: 4) {
                Text("Rewards:").font(.caption).bold()
                ForEach(quest.rewards) { reward in rewardRowView(reward: reward) }
            }
            
            switch quest.status {
            case .available:
                Button("Accept Quest") { acceptQuest(questId: quest.id) }.buttonStyle(.borderedProminent).tint(.blue).frame(maxWidth: .infinity)
            case .active: EmptyView()
            case .completed:
                Button("Claim Reward") { claimQuestReward(questId: quest.id) }.buttonStyle(.borderedProminent).tint(.green).frame(maxWidth: .infinity)
            }
        }
        .padding().background(Material.regular).cornerRadius(15).padding(.horizontal)
    }
    
    private func rewardRowView(reward: LootReward) -> some View {
        HStack {
            switch reward {
            case .gold(let amount):
                Image(systemName: "dollarsign.circle.fill").foregroundColor(.yellow)
                Text("\(amount) Gold")
            case .habitSeed(let seed):
                Image(systemName: seed.icon).foregroundColor(seed.rarity.color)
                Text(seed.name)
            case .item(let item, let quantity):
                Image(systemName: "square.stack.3d.up.fill").foregroundColor(item.rarity.color)
                Text("\(item.name) (x\(quantity))")
            case .rune(let quantity):
                Text("🌀 \(quantity) Runes")
            case .cropSeed(let crop, let quantity):
                Image(systemName: crop.icon).foregroundColor(.brown)
                Text("\(crop.name) Seed (x\(quantity))")
            case .treeSapling(let tree, let quantity):
                Image(systemName: tree.icon).foregroundColor(.green)
                Text("\(tree.name) Sapling (x\(quantity))")
            }
        }
        .font(.caption)
    }

    // MARK: - Inventory, Equipment & Crafting Views
    private var inventoryView: some View {
        ScrollView {
            VStack(alignment: .leading) {
                Text("Inventory").font(.largeTitle).bold().padding()
                Text("Gold: \(currency) 🪙").font(.title3).padding(.horizontal)
                let sortedInventory = inventory.keys.sorted { $0.name < $1.name }
                ForEach(sortedInventory, id: \.self) { item in
                    inventoryItemRow(item: item, count: inventory[item]!)
                }
            }
        }
    }
    
    private func inventoryItemRow(item: Item, count: Int) -> some View {
        HStack {
            VStack(alignment: .leading) {
                Text("\(item.name) (x\(count))").bold()
                Text(item.description).font(.caption).foregroundColor(.secondary)
            }
            Spacer()
            switch item.itemType {
            case .equippable:
                Button("Equip") { equipItem(item) }.buttonStyle(.bordered).tint(item.rarity.color)
            case .consumable:
                Button("Use") { useItem(item) }.buttonStyle(.bordered).tint(item.rarity.color)
            case .material, .seed, .sapling, .provision: // UPDATED
                Text(item.itemType.rawValue.capitalized).font(.caption).foregroundColor(.secondary)
            }
        }
        .padding().background(Material.regular).cornerRadius(10).padding(.horizontal)
    }
    
    private var characterEquipmentSheet: some View {
        NavigationView {
            VStack(alignment: .leading, spacing: 15) {
                Text("Character & Equipment")
                    .font(.largeTitle).bold()
                    .padding()
                    .frame(maxWidth: .infinity, alignment: .center)

                CharacterView().frame(maxWidth: .infinity, alignment: .center)
                
                VStack(alignment: .leading, spacing: 8) {
                    Text("Active Bonuses").font(.headline)
                    Divider()
                    
                    let totalBonuses = calculateTotalBonuses()
                    if totalBonuses.isEmpty && !equippedGear.values.contains(where: { $0.name == "Ring of Minor Prosperity" }) {
                        Text("No active bonuses from gear.").font(.caption).foregroundColor(.secondary)
                    } else {
                        ForEach(totalBonuses.keys.sorted(by: { $0.rawValue < $1.rawValue }), id: \.self) { skill in
                            HStack {
                                Text("\(skill.rawValue.capitalized) XP Bonus:")
                                Spacer()
                                Text("+\(Int((totalBonuses[skill] ?? 0) * 100))%")
                                    .fontWeight(.bold)
                                    .foregroundColor(.green)
                            }
                        }
                        
                        if equippedGear.values.contains(where: { $0.name == "Ring of Minor Prosperity" }) {
                            HStack {
                                Text("Gold Find Bonus:")
                                Spacer()
                                Text("+2%")
                                    .fontWeight(.bold)
                                    .foregroundColor(.yellow)
                            }
                        }
                    }
                }
                .padding()
                .background(Material.regular)
                .cornerRadius(10)
                .padding(.horizontal)
                
                ForEach(EquipmentSlot.allCases) { slot in
                    equipmentSlotRow(slot: slot)
                }
                Spacer()
            }
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") { showEquipmentSheet = false }
                }
            }
        }
    }
    
    private func equipmentSlotRow(slot: EquipmentSlot) -> some View {
        HStack {
            Text("\(slot.rawValue.capitalized):").bold().frame(width: 80, alignment: .leading)
            if let item = equippedGear[slot] {
                Text(item.name).foregroundColor(item.rarity.color)
                Spacer()
                Button("Unequip") { unequipItem(from: slot) }.buttonStyle(.bordered)
            } else {
                Text("Empty").foregroundColor(.secondary)
                Spacer()
            }
        }
        .padding().background(Material.regular).cornerRadius(10).padding(.horizontal)
    }

    private var craftingView: some View {
        ScrollView {
            VStack(alignment: .leading) {
                Text("Crafting Station").font(.largeTitle).bold().padding()
                ForEach(masterRecipeList) { recipe in
                    recipeCardView(recipe: recipe)
                }
            }
        }
    }
    
    private func recipeCardView(recipe: Recipe) -> some View {
        VStack(alignment: .leading) {
            Text("Craft: \(recipe.craftedItem.name)").font(.headline)
            Divider()
            Text("Requires:").font(.caption).bold()
            ForEach(recipe.requiredMaterials.keys.sorted(by: { $0.name < $1.name }), id: \.self) { material in
                let requiredCount = recipe.requiredMaterials[material]!
                let userCount = inventory[material] ?? 0
                Text("- \(material.name): \(userCount) / \(requiredCount)").foregroundColor(userCount >= requiredCount ? .primary : .red)
            }
            Text("- Gold: \(currency) / \(recipe.requiredGold)").foregroundColor(currency >= recipe.requiredGold ? .primary : .red)
            Button("Craft") { craftItem(recipe) }.buttonStyle(.borderedProminent).disabled(!canCraft(recipe)).frame(maxWidth: .infinity)
        }
        .padding().background(Material.regular).cornerRadius(10).padding(.horizontal)
    }
    
    // MARK: - Spellbook & Buff Views
    private var spellbookView: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("Spellbook").font(.largeTitle).bold().padding([.horizontal, .top])
                Text("Runes: \(runes) 🌀").font(.title2).padding(.horizontal)
                
                if unlockedSpells.isEmpty {
                    Text("Level up to learn new spells.").padding().frame(maxWidth: .infinity).background(Color.gray.opacity(0.1)).cornerRadius(10).padding(.horizontal)
                } else {
                    ForEach(unlockedSpells) { spell in
                        spellCardView(spell: spell)
                    }
                }
            }
        }
    }
    
    private func spellCardView(spell: Spell) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(spell.name).font(.headline)
            Text(spell.description).font(.caption).foregroundColor(.secondary)
            Divider()
            HStack {
                Text("Cost: \(spell.runeCost) 🌀")
                Spacer()
                Button("Cast") { castSpell(spell) }
                    .buttonStyle(.bordered).tint(.purple)
                    .disabled(runes < spell.runeCost)
            }
        }
        .padding()
        .background(Material.regular)
        .cornerRadius(15)
        .padding(.horizontal)
    }
    
    @ViewBuilder
    private func activeBuffsView() -> some View {
        if isDoubleXpNextTask || !activeBuffs.isEmpty {
            VStack(alignment: .leading) {
                Text("Active Effects")
                    .font(.caption).bold().padding(.horizontal)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack {
                        if isDoubleXpNextTask {
                            buffIcon(systemName: "sparkles", color: .purple, text: "2x XP")
                        }
                        ForEach(activeBuffs.keys.sorted(by: { $0.hashValue < $1.hashValue }), id: \.self) { effect in
                            if let expiryDate = activeBuffs[effect] {
                                buffIcon(systemName: "dollarsign.circle.fill", color: .yellow, text: timeRemaining(until: expiryDate))
                            }
                        }
                    }
                    .padding(.horizontal)
                }
            }
            .padding(.vertical, 8)
        }
    }
    
    private func buffIcon(systemName: String, color: Color, text: String) -> some View {
        HStack {
            Image(systemName: systemName)
            Text(text)
        }
        .font(.caption)
        .padding(8)
        .background(color.opacity(0.2))
        .foregroundColor(color)
        .cornerRadius(10)
    }

    // MARK: - NEW: Sanctuary View (Replaces Passive View)
    private var sanctuaryView: some View {
        ZStack {
            // Gradient Background
            LinearGradient(gradient: Gradient(colors: [Color.blue.opacity(0.3), Color.purple.opacity(0.5)]), startPoint: .topLeading, endPoint: .bottomTrailing)
                .ignoresSafeArea()

            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    Text("Your Sanctuary").font(.largeTitle).bold().padding([.horizontal, .top])
                    Text("Cultivate your habits, grow powerful materials, and nurture legendary trees.").font(.subheadline).foregroundColor(.secondary).padding(.horizontal)

                    // --- *** NEW: Obsidian Gymnasium Link *** ---
                    NavigationLink(destination: ObsidianGymnasiumView(willpower: $willpower, currentStatue: $currentStatue, onChisel: chiselStatue, onComplete: completeStatue)) {
                        HStack {
                            Image(systemName: "figure.strengthtraining.traditional")
                            Text("Obsidian Gymnasium")
                            Spacer()
                            Image(systemName: "chevron.right")
                        }
                        .padding()
                        .background(Material.ultraThick)
                        .cornerRadius(10)
                        .padding(.horizontal)
                    }

                    // --- *** NEW: Landmark Link *** ---
                    if let landmark = sanctuaryLandmark {
                         NavigationLink(destination: LandmarkView(
                             landmark: landmark,
                             currentStage: $landmarkCurrentStage,
                             contributedMaterials: $landmarkContributedMaterials,
                             contributedGold: $landmarkContributedGold,
                             inventory: $inventory,
                             currency: $currency,
                             onContribute: contributeToLandmark,
                             onCompleteStage: completeLandmarkStage
                         )) {
                             HStack {
                                 Image(systemName: "pyramid.fill")
                                 Text(landmark.name)
                                 Spacer()
                                 Image(systemName: "chevron.right")
                             }
                             .padding()
                             .background(Material.ultraThick)
                             .cornerRadius(10)
                             .padding(.horizontal)
                         }
                     }

                    // --- NEW: Guild Hall Link ---
                    NavigationLink(destination: GuildHallView(guildMembers: $guildMembers, masterGuildList: $masterGuildList, currency: $currency, onHire: hireGuildMember, onUpgrade: upgradeGuildMember, getHireCost: getHireCost, onAddXP: addXpToGuildMember, onSpecialize: specializeGuildMember)) {
                        HStack {
                            Image(systemName: "person.3.fill")
                            Text("Sanctuary Guild Hall")
                            Spacer()
                            Image(systemName: "chevron.right")
                        }
                        .padding()
                        .background(Material.regular)
                        .cornerRadius(10)
                        .padding(.horizontal)
                    }
                    
                    // --- *** NEW: Expedition Board Link *** ---
                    NavigationLink(destination: ExpeditionsView(
                        masterExpeditionList: $masterExpeditionList,
                        activeExpeditions: $activeExpeditions,
                        guildMembers: $guildMembers,
                        inventory: $inventory,
                        now: $now,
                        onLaunch: launchExpedition
                    )) {
                        HStack {
                            Image(systemName: "map.fill")
                            Text("Expedition Board")
                            Spacer()
                            Image(systemName: "chevron.right")
                        }
                        .padding()
                        .background(Material.regular)
                        .cornerRadius(10)
                        .padding(.horizontal)
                    }


                    // --- Section for Habit Garden ---
                    sanctuarySectionView(
                        title: "Habit Garden",
                        itemCount: plantedHabits.count,
                        maxItems: maxPlantedHabits,
                        emptyText: "Plant Habit Seeds from your pouch to gain passive bonuses!",
                        content: {
                            ForEach(plantedHabits) { habit in
                                gardenPlotView(habit: habit)
                                    .transition(.scale.animation(.spring()))
                            }
                        }
                    )
                    
                    // --- Section for Alchemist's Greenhouse ---
                    sanctuarySectionView(
                        title: "Alchemist's Greenhouse",
                        itemCount: plantedCrops.count,
                        maxItems: maxPlantedCrops,
                        emptyText: "Plant Crop Seeds to grow valuable crafting materials.",
                        content: {
                            ForEach(plantedCrops) { crop in
                                cropPlotView(crop: crop)
                                    .transition(.scale.animation(.spring()))
                            }
                        }
                    )
                    
                    // --- Section for Grove of Elders ---
                    sanctuarySectionView(
                        title: "Grove of Elders",
                        itemCount: plantedTrees.count,
                        maxItems: maxPlantedTrees,
                        emptyText: "Plant rare Tree Saplings for immense long-term rewards.",
                        content: {
                            ForEach(plantedTrees) { tree in
                                treePlotView(tree: tree)
                                    .transition(.scale.animation(.spring()))
                            }
                        }
                    )
                    
                    // --- Section for Seed Pouch ---
                    Section(header: Text("Gardening Pouch").font(.title2).bold().padding(.horizontal)) {
                        if habitSeeds.isEmpty && cropSeeds.isEmpty && treeSaplings.isEmpty {
                            Text("Complete tasks and quests to find seeds and saplings.").padding().frame(maxWidth: .infinity).background(Material.thin).cornerRadius(10).padding(.horizontal)
                        } else {
                            VStack(spacing: 12) {
                                ForEach(habitSeeds.keys.sorted(by: { $0.name < $1.name }), id: \.self) { seed in
                                    habitSeedPouchItemView(seed: seed, count: habitSeeds[seed]!)
                                }
                                ForEach(cropSeeds.keys.sorted(by: { $0.name < $1.name }), id: \.self) { crop in
                                    cropSeedPouchItemView(crop: crop, count: cropSeeds[crop]!)
                                }
                                ForEach(treeSaplings.keys.sorted(by: { $0.name < $1.name }), id: \.self) { tree in
                                    treeSaplingPouchItemView(tree: tree, count: treeSaplings[tree]!)
                                }
                            }
                            .padding(.horizontal)
                        }
                    }
                }
                .padding(.vertical)
            }
        }
    }

    // Generic view for a Sanctuary section
    @ViewBuilder
    private func sanctuarySectionView<Content: View>(title: String, itemCount: Int, maxItems: Int, emptyText: String, @ViewBuilder content: () -> Content) -> some View {
        Section(header: Text("\(title) (\(itemCount)/\(maxItems))").font(.title2).bold().padding(.horizontal)) {
            if itemCount == 0 {
                Text(emptyText)
                    .padding()
                    .frame(maxWidth: .infinity)
                    .background(Material.thin)
                    .cornerRadius(10)
                    .padding(.horizontal)
            } else {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 110))], spacing: 16) {
                    content()
                }
                .padding(.horizontal)
            }
        }
    }
    
    private func gardenPlotView(habit: PlantedHabit) -> some View {
        var growTime = habit.seed.growTime
        if habit.seed.associatedSkill == .mind, equippedGear.values.contains(where: { $0.specialEffect == .mindSeedGrowthBonus }) {
            growTime *= 0.9 // 10% reduction
        }
        if equippedGear.values.contains(where: { $0.specialEffect == .habitSeedGrowthBonus }) {
            growTime *= 0.85 // 15% reduction
        }
        let timePassed = now.timeIntervalSince(habit.plantedAt)
        let progress = min(timePassed / growTime, 1.0)
        let ready = progress >= 1.0
        
        return VStack(spacing: 8) {
            ZStack {
                Circle()
                    .fill(habit.seed.rarity.color.opacity(0.2))
                    .frame(width: 70, height: 70)
                
                Image(systemName: habit.seed.icon)
                    .font(.largeTitle)
                    .foregroundColor(habit.seed.rarity.color)
                    .opacity(ready ? 1.0 : 0.5 + (progress * 0.5))
                    .scaleEffect(ready ? 1.1 : 1.0)
                
                if ready {
                    Image(systemName: "sparkles")
                        .foregroundColor(.yellow)
                        .font(.title)
                        .transition(.scale.animation(.spring()))
                        .shadow(color: .yellow, radius: 10)
                }
            }
            .frame(height: 70)
            
            Text(habit.seed.name).font(.caption).bold().lineLimit(1)
            
            if ready {
                Button("Harvest") { withAnimation { harvestHabit(habit) } }
                    .buttonStyle(.borderedProminent).tint(.green).font(.caption)
                    .transition(.opacity)
            } else {
                ProgressView(value: progress)
                    .progressViewStyle(LinearProgressViewStyle(tint: habit.seed.rarity.color))
                Text(timeRemaining(until: habit.plantedAt.addingTimeInterval(growTime)))
                    .font(.caption2).foregroundColor(.secondary)
            }
        }
        .padding()
        .background(Material.regular)
        .cornerRadius(15)
        .shadow(radius: 5)
    }

    private func cropPlotView(crop: PlantedCrop) -> some View {
        let timePassed = now.timeIntervalSince(crop.plantedAt)
        let progress = min(timePassed / crop.crop.growTime, 1.0)
        let ready = progress >= 1.0
        
        return VStack(spacing: 8) {
            ZStack {
                Circle()
                    .fill(Color.brown.opacity(0.2))
                    .frame(width: 70, height: 70)
                
                Image(systemName: crop.crop.icon)
                    .font(.largeTitle)
                    .foregroundColor(.brown)
                    .opacity(ready ? 1.0 : 0.5 + (progress * 0.5))
                    .scaleEffect(ready ? 1.1 : 1.0)
                
                if ready {
                    Image(systemName: "star.fill")
                        .foregroundColor(.yellow)
                        .transition(.scale.animation(.spring()))
                        .shadow(color: .yellow, radius: 10)
                }
            }
            .frame(height: 70)
            
            Text(crop.crop.name).font(.caption).bold().lineLimit(1)
            
            if ready {
                Button("Harvest") { withAnimation { harvestCrop(crop) } }
                    .buttonStyle(.borderedProminent).tint(.orange).font(.caption)
                    .transition(.opacity)
            } else {
                ProgressView(value: progress)
                    .progressViewStyle(LinearProgressViewStyle(tint: .brown))
                Text(timeRemaining(until: crop.plantedAt.addingTimeInterval(crop.crop.growTime)))
                    .font(.caption2).foregroundColor(.secondary)
            }
        }
        .padding()
        .background(Material.regular)
        .cornerRadius(15)
        .shadow(radius: 5)
    }
    
    private func treePlotView(tree: PlantedTree) -> some View {
        // **MODIFIED**: Use total level from all Grove Keepers
        let totalGroveKeeperLevel = guildMembers.filter { $0.role == .groveKeeper }.reduce(0) { $0 + $1.level }
        let growthMultiplier = 1.0 + (Double(totalGroveKeeperLevel) * 0.05)
        let effectiveGrowTime = tree.tree.growTime / growthMultiplier

        let timePassed = now.timeIntervalSince(tree.plantedAt)
        let progress = min(timePassed / effectiveGrowTime, 1.0)
        let ready = progress >= 1.0
        let canTend = tree.lastTended == nil || !Calendar.current.isDateInToday(tree.lastTended!)
        
        return VStack(spacing: 8) {
            ZStack {
                Circle()
                    .fill(Color.green.opacity(0.2))
                    .frame(width: 70, height: 70)
                
                Image(systemName: tree.tree.icon)
                    .font(.largeTitle)
                    .foregroundColor(.green)
                    .opacity(ready ? 1.0 : 0.2 + (progress * 0.8))
                    .scaleEffect(ready ? 1.2 : 1.0)
                
                if ready {
                    Image(systemName: "sparkles")
                        .foregroundColor(.yellow)
                        .font(.largeTitle)
                        .transition(.scale.animation(.spring()))
                        .shadow(color: .yellow, radius: 10)
                }
            }
            .frame(height: 70)
            
            Text(tree.tree.name).font(.caption).bold().lineLimit(1)
            
            if ready {
                Button("Harvest") { withAnimation { harvestTree(tree) } }
                    .buttonStyle(.borderedProminent).tint(.green).font(.caption)
                    .transition(.opacity)
            } else {
                ProgressView(value: progress)
                    .progressViewStyle(LinearProgressViewStyle(tint: .green))
                Button(action: { tendTree(tree) }) {
                    Label("Tend", systemImage: "hand.point.up.left.fill")
                }
                .font(.caption2)
                .tint(.cyan)
                .disabled(!canTend)
            }
        }
        .padding()
        .background(Material.regular)
        .cornerRadius(15)
        .shadow(radius: 5)
    }
    
    private func habitSeedPouchItemView(seed: HabitSeed, count: Int) -> some View {
        HStack {
            Image(systemName: seed.icon).font(.title).foregroundColor(seed.rarity.color).frame(width: 40)
            VStack(alignment: .leading) {
                Text("\(seed.name) (x\(count))").bold()
                Text(seed.description).font(.caption2).italic().foregroundColor(.secondary)
            }
            Spacer()
            Button(action: { withAnimation { plantHabitSeed(seed) } }) { Text("Plant") }
                .buttonStyle(.bordered).tint(seed.rarity.color).disabled(plantedHabits.count >= maxPlantedHabits)
        }
        .padding().background(Material.thin).cornerRadius(10)
    }
    
    private func cropSeedPouchItemView(crop: Crop, count: Int) -> some View {
        HStack {
            Image(systemName: crop.icon).font(.title).foregroundColor(.brown).frame(width: 40)
            VStack(alignment: .leading) {
                Text("\(crop.name) (x\(count))").bold()
                Text(crop.description).font(.caption2).italic().foregroundColor(.secondary)
            }
            Spacer()
            Button(action: { withAnimation { plantCrop(crop) } }) { Text("Plant") }
                .buttonStyle(.bordered).tint(.brown).disabled(plantedCrops.count >= maxPlantedCrops)
        }
        .padding().background(Material.thin).cornerRadius(10)
    }
    
    private func treeSaplingPouchItemView(tree: Tree, count: Int) -> some View {
        HStack {
            Image(systemName: tree.icon).font(.title).foregroundColor(.green).frame(width: 40)
            VStack(alignment: .leading) {
                Text("\(tree.name) (x\(count))").bold()
                Text(tree.description).font(.caption2).italic().foregroundColor(.secondary)
            }
            Spacer()
            Button(action: { withAnimation { plantTree(tree) } }) { Text("Plant") }
                .buttonStyle(.bordered).tint(.green).disabled(plantedTrees.count >= maxPlantedTrees)
        }
        .padding().background(Material.thin).cornerRadius(10)
    }
    
    // MARK: - Store View
    private var storeView: some View {
        VStack(spacing: 20) {
            Text("Treasure Trove").font(.largeTitle).bold().padding()
            Image(systemName: "shippingbox.fill")
                .font(.system(size: 80))
                .foregroundColor(.brown)
            Text("Mysterious Chest")
                .font(.title2).bold()
            Text("Contains 2-5 random rewards, including rare items, seeds, and currency!")
                .font(.caption)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal)
            
            Button(action: { openTreasureChest() }) {
                Text("Buy & Open (500 G)")
            }
            .buttonStyle(.borderedProminent)
            .tint(.yellow)
            .disabled(currency < 500)
            
            Spacer()
        }
    }

    // MARK: - Popups & Banners
    @ViewBuilder
    private var bannerOverlay: some View {
        VStack {
            if showLevelUpBanner { levelUpBannerView }
            if showGoldPop { goldPopupView }
            if showNewSeedBanner { newSeedBannerView }
            if showDailyRewardBanner { dailyRewardBannerView }
            if showItemDropBanner { itemDropBannerView }
            if showConsumableRewardBanner { consumableRewardBannerView }
            Spacer()
        }
        .animation(.spring(), value: showLevelUpBanner)
        .animation(.spring(), value: showGoldPop)
        .animation(.spring(), value: showNewSeedBanner)
        .animation(.spring(), value: showDailyRewardBanner)
        .animation(.spring(), value: showItemDropBanner)
        .animation(.spring(), value: showConsumableRewardBanner)
    }

    private var newSeedBannerView: some View {
        Text("🌱 You earned a \(lastEarnedSeedName)! Check your Sanctuary.")
            .padding().background(.blue).foregroundColor(.white).cornerRadius(10)
            .transition(.move(edge: .top).combined(with: .opacity))
            .onAppear { DispatchQueue.main.asyncAfter(deadline: .now() + 3) { showNewSeedBanner = false } }
    }
    
    private var dailyRewardBannerView: some View {
        VStack(alignment: .leading) {
            Text("☀️ Daily Habits Complete!").font(.headline).bold()
            Text("You found a cache in your pouch:")
            ForEach(lastDailyRewards, id: \.self) { reward in
                rewardRowView(reward: reward)
            }
        }
        .padding().frame(maxWidth: .infinity).background(Color.green.opacity(0.9)).foregroundColor(.white).cornerRadius(10).padding(.horizontal)
        .transition(.move(edge: .top).combined(with: .opacity))
        .onAppear { DispatchQueue.main.asyncAfter(deadline: .now() + 4) { showDailyRewardBanner = false } }
    }
    
    private var itemDropBannerView: some View {
        Text("🎁 You found a \(lastDroppedItemName)!")
            .padding()
            .background(Color.purple.opacity(0.9))
            .foregroundColor(.white)
            .cornerRadius(10)
            .padding(.horizontal)
            .transition(.move(edge: .top).combined(with: .opacity))
            .onAppear { DispatchQueue.main.asyncAfter(deadline: .now() + 3) { showItemDropBanner = false } }
    }
    
    private var consumableRewardBannerView: some View {
        Text(lastConsumableRewardText)
            .padding()
            .background(Color.cyan.opacity(0.9))
            .foregroundColor(.white)
            .cornerRadius(10)
            .padding(.horizontal)
            .transition(.move(edge: .top).combined(with: .opacity))
            .onAppear {
                DispatchQueue.main.asyncAfter(deadline: .now() + 3) {
                    showConsumableRewardBanner = false
                }
            }
    }
    
    private var levelUpBannerView: some View {
        Text("🎉 Level Up! \(leveledSkillName) is now Level \(leveledSkillLevel)! 🎉")
            .padding().background(.green).foregroundColor(.white).cornerRadius(10)
            .transition(.move(edge: .top).combined(with: .opacity))
            .onAppear { DispatchQueue.main.asyncAfter(deadline: .now() + 3) { showLevelUpBanner = false } }
    }
    
    private var goldPopupView: some View {
        Text("+\(lastGoldAmount) Gold!")
            .padding().background(Color.yellow.opacity(0.9)).cornerRadius(10)
            .transition(.scale.combined(with: .opacity))
            .onAppear { DispatchQueue.main.asyncAfter(deadline: .now() + 2) { showGoldPop = false } }
    }
    
    private var questRewardPopup: some View {
        VStack(spacing: 20) {
            Text("Quest Complete!").font(.largeTitle).bold()
            Text("You earned the following rewards:").font(.headline)
            ForEach(lastQuestRewards) { reward in
                rewardRowView(reward: reward)
            }
            Button("Awesome!") { showQuestRewardPopup = false }
                .buttonStyle(.borderedProminent).tint(.green)
        }
        .padding()
    }
    
    private var chestRewardPopup: some View {
        VStack(spacing: 20) {
            Text("Chest Opened!").font(.largeTitle).bold()
            Text("You received:").font(.headline)
            ForEach(lastChestRewards) { reward in
                rewardRowView(reward: reward)
            }
            Button("Awesome!") { showChestRewardPopup = false }
                .buttonStyle(.borderedProminent).tint(.green)
        }
        .padding()
    }
    
    private var passiveReportPopup: some View {
        VStack(spacing: 20) {
            Text("While You Were Away...").font(.largeTitle).bold()
            if let report = lastPassiveReport {
                if report.isEmpty {
                    Text("Your Sanctuary Guild is ready for action!").foregroundColor(.secondary)
                } else {
                    Text("Your Guild has been hard at work:").font(.headline)
                    if report.plantsHarvested > 0 {
                        Text("🌱 Harvested \(report.plantsHarvested) plants")
                    }
                    if report.treesTended > 0 {
                        Text("🌳 Tended to \(report.treesTended) saplings")
                    }
                    if !report.alchemyCreations.isEmpty {
                        Text("⚗️ Alchemical Creations:").font(.headline).padding(.top)
                        ForEach(report.alchemyCreations) { reward in
                            rewardRowView(reward: reward)
                        }
                    }
                    if !report.itemsFound.isEmpty {
                        Text("🎁 Found Items:").font(.headline).padding(.top)
                        ForEach(report.itemsFound) { reward in
                            rewardRowView(reward: reward)
                        }
                    }
                }
            }
            Button("Great!") { showPassiveReportPopup = false }
                .buttonStyle(.borderedProminent).tint(.blue)
        }
        .padding()
    }
    
    // *** NEW: Expedition Report Popup ***
    private var expeditionReportPopup: some View {
        VStack(spacing: 16) {
            Text("Expedition Complete!")
                .font(.largeTitle).bold()
            
            if let report = lastExpeditionReport {
                Text(report.expeditionName)
                    .font(.title2)
                
                Text("Result: \(report.successLevel.rawValue.capitalized)")
                    .font(.headline)
                    .foregroundColor(report.successLevel == .failure ? .red : .green)
                
                ScrollView {
                    VStack(alignment: .leading, spacing: 8) {
                        ForEach(report.log, id: \.self) { logEntry in
                            Text("• \(logEntry)")
                                .font(.caption)
                        }
                    }
                }
                .frame(maxHeight: 150)
                .padding()
                .background(Color.black.opacity(0.1))
                .cornerRadius(10)
                
                Text("Rewards Claimed:")
                    .font(.headline)
                
                if report.rewards.isEmpty {
                    Text("No rewards were recovered.")
                        .foregroundColor(.secondary)
                } else {
                    ForEach(report.rewards, id: \.self) { reward in
                        rewardRowView(reward: reward)
                    }
                }
            }
            
            Button("Dismiss") { showExpeditionReportPopup = false }
                .buttonStyle(.borderedProminent)
                .tint(.blue)
        }
        .padding()
    }


    // MARK: - Logic Implementation
    
    private func setupGameData() {
        // --- Materials ---
        let focusedEssence = Item(name: "Focused Essence", description: "A crystalline fragment shimmering with pure mental energy.", rarity: .common, itemType: .material)
        let runeItem = Item(name: "Rune", description: "A foundational component for powerful crafting recipes.", rarity: .rare, itemType: .material)
        
        // --- Potions (Instant Effect) ---
        let potionOfVigor = Item(name: "Potion of Vigor", description: "A bubbling green liquid that grants a quick burst of energy.", rarity: .common, itemType: .consumable, effect: .experienceBurst(skill: .vitality, amount: 50))
        let potionOfClarity = Item(name: "Potion of Clarity", description: "A clear, crisp liquid that sharpens your thoughts.", rarity: .common, itemType: .consumable, effect: .experienceBurst(skill: .mind, amount: 50))
        let elixirOfStrength = Item(name: "Elixir of Strength", description: "A thick, red potion that courses through your veins with power.", rarity: .rare, itemType: .consumable, effect: .experienceBurst(skill: .strength, amount: 150))
        
        // --- Scrolls (Temporary Buffs) ---
        let scrollOfPower = Item(name: "Scroll of Power", description: "Unfurl this scroll to double the experience gained from your next task.", rarity: .common, itemType: .consumable, effect: .castSpell(.doubleXP))
        let scrollOfFortune = Item(name: "Scroll of Fortune", description: "This scroll glitters with luck, increasing your chances of finding treasure.", rarity: .rare, itemType: .consumable, effect: .temporaryBuff(.doubleTaskRewardChance(duration: 900))) // 15 minutes
        let scrollOfTheFlowState = Item(name: "Scroll of the Flow State", description: "The writings on this scroll seem to shift and move, drawing you into a state of deep focus.", rarity: .epic, itemType: .consumable, effect: .temporaryBuff(.flowXpBoost(multiplier: 1.5, duration: 3600))) // 1 hour
        
        // --- Unique Consumables ---
        let elixirOfSecondWind = Item(name: "Elixir of Second Wind", description: "A swirling, shimmering liquid. Drinking it feels like a fresh start.", rarity: .rare, itemType: .consumable, effect: .refreshRandomTask)
        let draughtOfThePhoenix = Item(name: "Draught of the Phoenix", description: "A legendary potion that tastes of ash and rebirth. It protects against failure.", rarity: .epic, itemType: .consumable, effect: .passiveStreakShield)
        
        // --- Head Slot ---
        let simpleHeadband = Item(name: "Simple Headband", description: "A basic cloth headband. It helps keep the sweat out of your eyes.", rarity: .common, itemType: .equippable, slot: .head, statBonuses: [.vitality: 0.02])
        let apprenticesHat = Item(name: "Apprentice's Hat", description: "A slightly worn hat that seems to hum with latent knowledge.", rarity: .rare, itemType: .equippable, slot: .head, statBonuses: [.mind: 0.05])
        let crownOfFocus = Item(name: "Crown of Focus", description: "A radiant crown that silences distractions and clarifies thought.", rarity: .epic, itemType: .equippable, slot: .head, statBonuses: [.mind: 0.10, .flow: 0.10], specialEffect: .weeklyStreakShield)
        
        // --- Body Slot ---
        let sturdyTunic = Item(name: "Sturdy Tunic", description: "A well-made tunic that provides comfort and a sense of security.", rarity: .common, itemType: .equippable, slot: .body, statBonuses: [.awareness: 0.02])
        let scholarsRobes = Item(name: "Scholar's Robes", description: "Flowing robes that make settling into a long study session feel natural.", rarity: .rare, itemType: .equippable, slot: .body, statBonuses: [.mind: 0.07], specialEffect: .mindSeedGrowthBonus)
        let armorOfWillpower = Item(name: "Armor of Willpower", description: "Imposing plate armor that feels surprisingly light. It radiates an aura of pure determination.", rarity: .epic, itemType: .equippable, slot: .body, statBonuses: [.strength: 0.15, .vitality: 0.10])
        
        // --- Accessory Slot ---
        let ringOfMinorProsperity = Item(name: "Ring of Minor Prosperity", description: "A simple copper ring that seems to attract loose change.", rarity: .common, itemType: .equippable, slot: .accessory, statBonuses: [:]) // Gold bonus is a special case
        let gauntletsOfStrength = Item(name: "Gauntlets of Strength", description: "Heavy leather gauntlets that make every effort feel more impactful.", rarity: .rare, itemType: .equippable, slot: .accessory, statBonuses: [.strength: 0.10])
        let amuletOfFocus = Item(name: "Amulet of Focus", description: "A simple charm that seems to sharpen the mind.", rarity: .rare, itemType: .equippable, slot: .accessory, statBonuses: [.mind: 0.10])
        let chronomancersWatch = Item(name: "Chronomancer's Watch", description: "A complex timepiece that seems to bend time to your will.", rarity: .epic, itemType: .equippable, slot: .accessory, statBonuses: [.flow: 0.10], specialEffect: .runeConservation)

        // MARK: - NEW ITEMS
        
        // --- New Materials ---
        let sunstoneShard = Item(name: "Sunstone Shard", description: "A fragment that glows with the warmth of the sun. Used in vitality-based crafting.", rarity: .rare, itemType: .material)
        let shadowSilk = Item(name: "Shadow Silk", description: "Eerily smooth and dark silk. Used in awareness-based crafting.", rarity: .rare, itemType: .material)
        let joyfulEmber = Item(name: "Joyful Ember", description: "A small, warm ember that crackles with happiness. Used in joy-based crafting.", rarity: .common, itemType: .material)
        let perfectlyBalancedCog = Item(name: "Perfectly Balanced Cog", description: "A flawless gear that represents perfect harmony. Used in high-level flow crafting.", rarity: .epic, itemType: .material)
        let starlightAlgae = Item(name: "Starlight Algae", description: "Bioluminescent algae that glows with a soft, silver light.", rarity: .common, itemType: .material)
        let ironwoodBark = Item(name: "Ironwood Bark", description: "Remarkably tough bark from the legendary Ironwood tree.", rarity: .rare, itemType: .material)


        // --- New Consumables (Potions/Elixirs) ---
        let draughtOfThePatientScholar = Item(name: "Draught of the Patient Scholar", description: "A slow-acting but potent brew for the dedicated learner.", rarity: .rare, itemType: .consumable, effect: .experienceBurst(skill: .mind, amount: 200))
        let philterOfJoy = Item(name: "Philter of Joy", description: "Tastes like a fond memory. Instantly brightens your day.", rarity: .common, itemType: .consumable, effect: .experienceBurst(skill: .joy, amount: 75))
        let tinctureOfAwareness = Item(name: "Tincture of Awareness", description: "Helps you notice the little things.", rarity: .common, itemType: .consumable, effect: .experienceBurst(skill: .awareness, amount: 75))
        let flaskOfFlow = Item(name: "Flask of Flow", description: "Helps you get into the zone instantly.", rarity: .rare, itemType: .consumable, effect: .experienceBurst(skill: .flow, amount: 150))

        // --- New Consumables (Scrolls/Buffs) ---
        let scrollOfDiligence = Item(name: "Scroll of the Diligent Farmer", description: "A scroll that imbues your garden with life, speeding up all growth for 24 hours.", rarity: .rare, itemType: .consumable, effect: .temporaryBuff(.gardenGrowthBoost(multiplier: 1.5, duration: 86400)))
        let parchmentOfWisdom = Item(name: "Parchment of Financial Wisdom", description: "Ancient text that reveals the secrets of wealth management for 1 hour.", rarity: .rare, itemType: .consumable, effect: .temporaryBuff(.financeXpBoost(multiplier: 1.5, duration: 3600)))

        // --- New Equipment (Head) ---
        let helmOfInnerPeace = Item(name: "Helm of Inner Peace", description: "A simple helmet that quiets anxious thoughts.", rarity: .rare, itemType: .equippable, slot: .head, statBonuses: [.joy: 0.10])
        
        // --- NEW: Expedition Provisions ---
        let sturdyRations = Item(name: "Sturdy Rations", description: "A simple pack of food that prevents negative hunger events.", rarity: .common, itemType: .provision)
        
        masterItemList = [
            focusedEssence, runeItem, potionOfVigor, potionOfClarity, elixirOfStrength,
            scrollOfPower, scrollOfFortune, scrollOfTheFlowState, elixirOfSecondWind, draughtOfThePhoenix,
            simpleHeadband, apprenticesHat, crownOfFocus, sturdyTunic, scholarsRobes, armorOfWillpower,
            ringOfMinorProsperity, gauntletsOfStrength, amuletOfFocus, chronomancersWatch,
            sunstoneShard, shadowSilk, joyfulEmber, perfectlyBalancedCog, starlightAlgae, ironwoodBark,
            draughtOfThePatientScholar, philterOfJoy, tinctureOfAwareness, flaskOfFlow,
            scrollOfDiligence, parchmentOfWisdom, helmOfInnerPeace, sturdyRations
        ]
        
        masterRecipeList = [
            Recipe(craftedItem: elixirOfStrength, requiredMaterials: [potionOfVigor: 2, sunstoneShard: 1], requiredGold: 100),
            Recipe(craftedItem: scrollOfFortune, requiredMaterials: [joyfulEmber: 5, focusedEssence: 2], requiredGold: 250),
            Recipe(craftedItem: helmOfInnerPeace, requiredMaterials: [shadowSilk: 3, starlightAlgae: 5], requiredGold: 500)
        ]
        
        // --- Master Crop List ---
        masterCropList = [
            Crop(name: "Sun-Kissed Wheat", description: "Basic wheat that grows quickly.", growTime: 60, yield: joyfulEmber, yieldAmount: 2, icon: "leaf.fill"),
            Crop(name: "Glowcap Mushroom", description: "A mushroom that faintly glows.", growTime: 120, yield: starlightAlgae, yieldAmount: 1, icon: "circle.grid.3x3.fill")
        ]
        
        // --- Master Tree List ---
        masterTreeList = [
            Tree(name: "Ironwood Sapling", description: "A slow-growing but incredibly resilient tree.", growTime: 300, tendingCategory: .strength, finalReward: [.item(ironwoodBark, quantity: 5)], icon: "tree.fill")
        ]
        
        // --- Master Guild Member List ---
        masterGuildList = [
            SanctuaryGuildMember(name: "Elara", role: .forager),
            SanctuaryGuildMember(name: "Bram", role: .gardener),
            SanctuaryGuildMember(name: "Lyra", role: .groveKeeper),
            SanctuaryGuildMember(name: "Kael", role: .alchemist)
        ]
        
        // --- *** NEW: Master Expedition List *** ---
        masterExpeditionList = [
            Expedition(name: "Forage the Whispering Woods", location: "Whispering Woods", description: "A simple journey into the nearby woods to gather common herbs and materials.", duration: 60.0, difficulty: .easy, minMembers: 1, maxMembers: 3, requiredRoles: [.forager], lootTable: [.item(joyfulEmber, quantity: 3), .item(starlightAlgae, quantity: 2)], xpReward: 50),
            Expedition(name: "Explore the Sunken Ruins", location: "Sunken Ruins", description: "A dangerous trek into ancient, waterlogged ruins. Requires an alchemist to navigate the strange liquids.", duration: 180.0, difficulty: .medium, minMembers: 2, maxMembers: 3, requiredRoles: [.alchemist], lootTable: [.item(sunstoneShard, quantity: 2), .gold(500)], xpReward: 150),
            Expedition(name: "Clear the Glimmer-Moth Cave", location: "Glimmer-Moth Cave", description: "A difficult mission to clear out a cave infested with dangerous Glimmer-Moths. High strength is recommended.", duration: 300.0, difficulty: .hard, minMembers: 3, maxMembers: 3, requiredRoles: nil, lootTable: [.item(shadowSilk, quantity: 5), .rune(1)], xpReward: 300)
        ]
        
        // --- *** NEW: Setup Landmark *** ---
        let landmarkStages = [
            LandmarkStage(stage: 1, description: "Lay the foundation and align the first stone.", requiredMaterials: [ironwoodBark: 50], requiredGold: 1000, reward: .xpBoost),
            LandmarkStage(stage: 2, description: "Channel solar energy into the obelisk's core.", requiredMaterials: [sunstoneShard: 20], requiredGold: 5000, reward: .newDailyQuest),
            LandmarkStage(stage: 3, description: "Attune the obelisk to the flow of time with a rare artifact.", requiredMaterials: [:], requiredGold: 10000, reward: .buffDurationIncrease) // Note: Rare item from dungeon is a conceptual requirement for now
        ]
        sanctuaryLandmark = SanctuaryLandmark(name: "The Sunstone Obelisk", description: "A towering monument that will grant permanent blessings to your entire journey.", stages: landmarkStages)
        
        // --- NEW: Setup Statues ---
        masterStatueList = [
            Statue(name: "Statue of the Unwavering Hero", description: "A monument to sheer determination.", requiredWillpower: 1000, reward: .xpBoost),
            Statue(name: "Statue of the Tireless Guardian", description: "A symbol of endless fortitude.", requiredWillpower: 5000, reward: .newDailyQuest)
        ]
        
        // --- Starting Quests ---
        quests = [
            Quest(title: "The First Step", description: "Begin your journey by completing a single task.", type: .milestone(category: .strength, count: 1), rewards: [.gold(50), .item(potionOfVigor, quantity: 1)]),
            Quest(title: "A Studious Mind", description: "Knowledge is power. Complete 3 Mind tasks.", type: .milestone(category: .mind, count: 3), rewards: [.rune(1), .item(potionOfClarity, quantity: 2)]),
            Quest(title: "Joyful Beginnings", description: "Spread a little happiness by completing 3 Joy tasks.", type: .milestone(category: .joy, count: 3), rewards: [.gold(100), .habitSeed(masterHabitSeedList.first(where: { $0.associatedSkill == .joy })!)])
        ]
    }
    
    // MARK: - Game Logic Functions
    
    // *** NEW: Guild Member Specialization Logic ***
    private func addXpToGuildMember(memberId: UUID, amount: Int) {
        if let index = guildMembers.firstIndex(where: { $0.id == memberId }) {
            guildMembers[index].xp += amount
            // You could add a banner here to show the member gained XP
        }
    }

    private func specializeGuildMember(memberId: UUID, specialization: GuildSpecialization) {
        if let index = guildMembers.firstIndex(where: { $0.id == memberId }) {
            guildMembers[index].specialization = specialization
        }
    }
    
    private func handleTaskCompletion(task: TaskItem) {
        if let index = tasks.firstIndex(where: { $0.id == task.id }) {
            tasks[index].isCompleted = true
            
            var xpGained = task.xp
            if isDoubleXpNextTask {
                xpGained *= 2
                isDoubleXpNextTask = false
            }
            
            // Apply XP bonuses from equipment
            let totalBonuses = calculateTotalBonuses()
            let bonusMultiplier = totalBonuses[task.category] ?? 0.0
            xpGained = Int(Double(xpGained) * (1.0 + bonusMultiplier))
            
            // Grant XP to the relevant skill
            grantXP(to: task.category, amount: xpGained)
            
            // Track completed tasks for quests and history
            trackTaskCompletion(task: task)
            updateQuestProgress(for: task.category)
            
            // Random chance for gold or seed drop
            if Double.random(in: 0...1) < 0.2 { // 20% chance
                let goldAmount = Int.random(in: 10...50)
                currency += goldAmount
                lastGoldAmount = goldAmount
                showGoldPop = true
            }
            if Double.random(in: 0...1) < 0.1 { // 10% chance
                if let randomSeed = masterHabitSeedList.randomElement() {
                    habitSeeds[randomSeed, default: 0] += 1
                    lastEarnedSeedName = randomSeed.name
                    showNewSeedBanner = true
                }
            }
        }
    }
    
    private func grantXP(to skill: SkillCategory, amount: Int) {
        var currentXP: Int
        var currentLevel: Int
        
        // *** NEW: Apply Landmark XP Bonus ***
        var finalAmount = Double(amount)
        if landmarkAppliedBonuses.contains(.xpBoost) {
            finalAmount *= 1.01 // 1% bonus
        }
        
        switch skill {
        case .strength: (currentXP, currentLevel) = (xpStrength, levelStrength)
        case .mind: (currentXP, currentLevel) = (xpMind, levelMind)
        case .joy: (currentXP, currentLevel) = (xpJoy, levelJoy)
        case .vitality: (currentXP, currentLevel) = (xpVitality, levelVitality)
        case .awareness: (currentXP, currentLevel) = (xpAwareness, levelAwareness)
        case .flow: (currentXP, currentLevel) = (xpFlow, levelFlow)
        case .finance: (currentXP, currentLevel) = (xpFinance, levelFinance)
        case .other: (currentXP, currentLevel) = (xpOther, levelOther)
        }
        
        var newXP = currentXP + Int(finalAmount)
        var newLevel = currentLevel
        
        while newXP >= 100 {
            newXP -= 100
            newLevel += 1
            leveledSkillName = skill.rawValue.capitalized
            leveledSkillLevel = newLevel
            showLevelUpBanner = true
            unlockNewSpellsIfNeeded()
        }
        
        switch skill {
        case .strength: (xpStrength, levelStrength) = (newXP, newLevel)
        case .mind: (xpMind, levelMind) = (newXP, newLevel)
        case .joy: (xpJoy, levelJoy) = (newXP, newLevel)
        case .vitality: (xpVitality, levelVitality) = (newXP, newLevel)
        case .awareness: (xpAwareness, levelAwareness) = (newXP, newLevel)
        case .flow: (xpFlow, levelFlow) = (newXP, newLevel)
        case .finance: (xpFinance, levelFinance) = (newXP, newLevel)
        case .other: (xpOther, levelOther) = (newXP, newLevel)
        }
    }
    
    // MARK: - Sanctuary Logic
    
    private func harvestCrop(_ plantedCrop: PlantedCrop) {
        guard let index = plantedCrops.firstIndex(where: { $0.id == plantedCrop.id }) else { return }
        
        var finalYieldAmount = plantedCrop.crop.yieldAmount
        
        // **NEW**: Check for Botanist specialization
        let botanist = guildMembers.first { $0.role == .gardener && $0.specialization == .botanist }
        if botanist != nil {
            if Double.random(in: 0...1) < 0.10 { // 10% chance for double yield
                finalYieldAmount *= 2
                // You could show a special banner here for the bonus!
                lastDroppedItemName = "Botanist Bonus! x2 \(plantedCrop.crop.yield.name)"
                showItemDropBanner = true
            }
        }
        
        inventory[plantedCrop.crop.yield, default: 0] += finalYieldAmount
        
        if !showItemDropBanner { // Avoid showing two banners at once
            lastDroppedItemName = "\(plantedCrop.crop.yield.name) (x\(finalYieldAmount))"
            showItemDropBanner = true
        }
        
        plantedCrops.remove(at: index)
    }
    
    // MARK: - *** NEW: Landmark Logic ***
    private func contributeToLandmark(item: Item, amount: Int) {
        let amountToContribute = min(amount, inventory[item] ?? 0)
        guard amountToContribute > 0 else { return }
        
        inventory[item, default: 0] -= amountToContribute
        landmarkContributedMaterials[item, default: 0] += amountToContribute
        saveLandmarkData()
    }

    private func contributeToLandmark(gold: Int) {
        let amountToContribute = min(gold, currency)
        guard amountToContribute > 0 else { return }
        
        currency -= amountToContribute
        landmarkContributedGold += amountToContribute
        saveLandmarkData()
    }
    
    private func completeLandmarkStage() {
        guard let landmark = sanctuaryLandmark, landmarkCurrentStage < landmark.stages.count else { return }
        
        let stage = landmark.stages[landmarkCurrentStage]
        
        // This is a simplified check. A real implementation would check all requirements.
        // For now, we'll assume the button is only enabled when requirements are met.
        
        // Apply the reward
        landmarkAppliedBonuses.insert(stage.reward)
        
        // Move to the next stage
        landmarkCurrentStage += 1
        
        // Reset contributions for the new stage
        landmarkContributedGold = 0
        landmarkContributedMaterials = [:]
        
        saveLandmarkData()
        
        // Show a banner or popup for completing the stage
        lastConsumableRewardText = "Landmark Stage Complete! Reward: \(stage.reward.description)"
        showConsumableRewardBanner = true
    }
    
    // MARK: - Passive Generation Logic
    private func calculatePassiveGeneration() {
        guard let lastCheck = lastPassiveCheck else {
            self.lastPassiveCheck = Date()
            return
        }
        
        let timePassed = Date().timeIntervalSince(lastCheck)
        var report = PassiveGenerationReport()
        
        for member in guildMembers {
            switch member.role {
            case .forager:
                // Forager logic remains the same
                break
            case .gardener:
                // Gardener logic remains the same
                break
            case .groveKeeper:
                // Grove Keeper logic remains the same
                break
            case .alchemist:
                let baseChance = Double(member.level) * 0.02
                var finalChance = baseChance
                
                // **NEW**: Check for Transmuter specialization
                if member.specialization == .transmuter {
                    finalChance += 0.15 // Add 15% bonus chance
                }
                
                let numberOfIntervals = Int(timePassed / 3600) // Number of 1-hour intervals
                for _ in 0..<numberOfIntervals {
                    if Double.random(in: 0...1) < finalChance {
                        // **NEW**: Elixir Master specialization logic
                        if member.specialization == .elixirMaster && Double.random(in: 0...1) < 0.25 { // 25% chance to make a potent potion
                            var potentPotion = masterItemList.first(where: { $0.name == "Potion of Vigor" })!
                            potentPotion.name = "Potent Potion of Vigor"
                            if case .experienceBurst(let skill, let amount) = potentPotion.effect {
                                potentPotion.effect = .experienceBurst(skill: skill, amount: Int(Double(amount) * 1.5)) // 50% stronger
                            }
                            report.alchemyCreations.append(.item(potentPotion, quantity: 1))
                        } else {
                            // Regular creation
                            if let randomPotion = masterItemList.filter({ $0.itemType == .consumable && $0.rarity == .common }).randomElement() {
                                report.alchemyCreations.append(.item(randomPotion, quantity: 1))
                            }
                        }
                    }
                }
            }
        }
        
        // Apply the generated rewards from the report
        if !report.isEmpty {
            for reward in report.itemsFound { grantLoot(reward) }
            for reward in report.alchemyCreations { grantLoot(reward) }
            
            self.lastPassiveReport = report
            self.showPassiveReportPopup = true
        }
        
        self.lastPassiveCheck = Date()
        saveGuildData()
    }
    
    // MARK: - *** NEW: Expedition Logic ***
    
    private func launchExpedition(expedition: Expedition, party: [SanctuaryGuildMember]) {
        // 1. Create the ActiveExpedition
        let newActiveExpedition = ActiveExpedition(
            expeditionId: expedition.id,
            partyMemberIds: party.map { $0.id },
            startTime: Date(),
            duration: expedition.duration
        )
        activeExpeditions.append(newActiveExpedition)
        
        // 2. Set guild members to be on an expedition
        for member in party {
            if let index = guildMembers.firstIndex(where: { $0.id == member.id }) {
                guildMembers[index].isOnExpedition = true
            }
        }
        saveExpeditionData()
        saveGuildData()
    }
    
    private func checkCompletedExpeditions() {
        // Iterate backwards to safely remove items
        for i in (0..<activeExpeditions.count).reversed() {
            let activeExpedition = activeExpeditions[i]
            if now >= activeExpedition.endTime {
                completeExpedition(activeExpedition)
                activeExpeditions.remove(at: i)
            }
        }
    }

    private func completeExpedition(_ activeExpedition: ActiveExpedition) {
        guard let expedition = masterExpeditionList.first(where: { $0.id == activeExpedition.expeditionId }) else { return }
        
        let party = activeExpedition.partyMemberIds.compactMap { memberId in
            guildMembers.first { $0.id == memberId }
        }
        
        var log: [String] = ["The expedition to \(expedition.location) has concluded."]
        var finalRewards: [LootReward] = []
        
        // --- Simulation Logic ---
        let partyLevel = party.reduce(0) { $0 + $1.level }
        var successScore = Double(partyLevel)
        
        // Event 1: Role-based positive event
        if party.contains(where: { $0.role == .gardener }) {
            log.append("The Gardener's knowledge of the land revealed a shortcut, reducing the journey's difficulty.")
            successScore += 5
        }
        
        // Event 2: Random challenge
        let challengeRoll = Double.random(in: 0...1)
        if challengeRoll < 0.4 { // 40% chance of a challenge
            log.append("A sudden rockslide blocked the path!")
            let strengthCheck = 10 // Difficulty of the challenge
            if partyLevel >= strengthCheck {
                log.append("The party's combined strength was enough to clear the rubble.")
                successScore += 10
            } else {
                log.append("The party was not strong enough and had to take a long detour.")
                successScore -= 10
            }
        } else {
            log.append("The journey was uneventful and the path was clear.")
        }
        
        // Event 3: Synergy event
        if party.contains(where: { $0.role == .alchemist }) && party.contains(where: { $0.role == .forager }) {
            log.append("The Forager found a strange glowing moss, which the Alchemist identified as a key ingredient for a rare potion recipe!")
            // In a real game, this could unlock a recipe. For now, it's a loot bonus.
            if let potion = masterItemList.first(where: { $0.name == "Potion of Clarity"}) {
                finalRewards.append(.item(potion, quantity: 1))
            }
        }
        
        // --- Determine Success Level ---
        let successLevel: ExpeditionSuccessLevel
        if successScore > Double(partyLevel) * 1.5 {
            successLevel = .perfectSuccess
            finalRewards.append(contentsOf: expedition.lootTable)
            finalRewards.append(.gold(expedition.xpReward * 2)) // Bonus gold
            log.append("A perfect success! The party returned with a massive haul.")
        } else if successScore > Double(partyLevel) * 0.8 {
            successLevel = .success
            finalRewards.append(contentsOf: expedition.lootTable)
            log.append("A great success! The party returned with all expected loot.")
        } else if successScore > 0 {
            successLevel = .partialSuccess
            // Half loot, rounded down
            let partialLoot = expedition.lootTable.compactMap { reward -> LootReward? in
                switch reward {
                case .gold(let amount): return .gold(amount / 2)
                case .item(let item, let quantity): return quantity > 1 ? .item(item, quantity: quantity/2) : nil
                default: return nil
                }
            }
            finalRewards.append(contentsOf: partialLoot)
            log.append("A partial success. The party recovered some loot but faced setbacks.")
        } else {
            successLevel = .failure
            log.append("The expedition was a failure. The party returned empty-handed and exhausted.")
        }
        
        // --- Grant Rewards & XP ---
        for reward in finalRewards {
            grantLoot(reward)
        }
        
        for memberId in activeExpedition.partyMemberIds {
            addXpToGuildMember(memberId: memberId, amount: expedition.xpReward)
        }
        
        // --- Create and Show Report ---
        let report = ExpeditionReport(
            expeditionName: expedition.name,
            partyNames: party.map { $0.name },
            log: log,
            rewards: finalRewards,
            successLevel: successLevel
        )
        
        self.lastExpeditionReport = report
        self.showExpeditionReportPopup = true
        
        // --- Clean Up ---
        for memberId in activeExpedition.partyMemberIds {
            if let index = guildMembers.firstIndex(where: { $0.id == memberId }) {
                guildMembers[index].isOnExpedition = false
            }
        }
        saveExpeditionData()
        saveGuildData()
    }

    
    // MARK: - Save/Load Logic
    private func saveLandmarkData() {
        let defaults = UserDefaults.standard
        defaults.set(landmarkCurrentStage, forKey: "landmarkCurrentStage")
        
        // Save contributions
        if let encodedContributions = try? JSONEncoder().encode(landmarkContributedMaterials) {
            defaults.set(encodedContributions, forKey: "landmarkContributedMaterials")
        }
        defaults.set(landmarkContributedGold, forKey: "landmarkContributedGold")
        
        // Save applied bonuses
        if let encodedBonuses = try? JSONEncoder().encode(Array(landmarkAppliedBonuses)) {
            defaults.set(encodedBonuses, forKey: "landmarkAppliedBonuses")
        }
    }

    private func loadLandmarkData() {
        let defaults = UserDefaults.standard
        landmarkCurrentStage = defaults.integer(forKey: "landmarkCurrentStage")
        
        // Load contributions
        if let savedContributions = defaults.data(forKey: "landmarkContributedMaterials") {
            if let decoded = try? JSONDecoder().decode([Item: Int].self, from: savedContributions) {
                landmarkContributedMaterials = decoded
            }
        }
        landmarkContributedGold = defaults.integer(forKey: "landmarkContributedGold")
        
        // Load applied bonuses
        if let savedBonuses = defaults.data(forKey: "landmarkAppliedBonuses") {
            if let decoded = try? JSONDecoder().decode([PermanentBonus].self, from: savedBonuses) {
                landmarkAppliedBonuses = Set(decoded)
            }
        }
    }
    
    // *** NEW: Save/Load for Expeditions ***
    private func saveExpeditionData() {
        if let encodedActive = try? JSONEncoder().encode(activeExpeditions) {
            UserDefaults.standard.set(encodedActive, forKey: "activeExpeditions")
        }
    }
    
    private func loadExpeditionData() {
        if let savedActive = UserDefaults.standard.data(forKey: "activeExpeditions") {
            if let decoded = try? JSONDecoder().decode([ActiveExpedition].self, from: savedActive) {
                activeExpeditions = decoded
            }
        }
    }
    
    // NEW: Save/Load for Gymnasium
    private func saveGymnasiumData() {
        let defaults = UserDefaults.standard
        defaults.set(willpower, forKey: "playerWillpower")
        if let encodedStatue = try? JSONEncoder().encode(currentStatue) {
            defaults.set(encodedStatue, forKey: "currentStatue")
        }
    }

    private func loadGymnasiumData() {
        let defaults = UserDefaults.standard
        self.willpower = defaults.integer(forKey: "playerWillpower")
        if let savedStatue = defaults.data(forKey: "currentStatue") {
            if let decoded = try? JSONDecoder().decode(Statue.self, from: savedStatue) {
                self.currentStatue = decoded
            }
        } else {
            // If no statue is saved, start with the first one from the master list.
            self.currentStatue = masterStatueList.first
        }
    }
    
    // MARK: - Dummy/Placeholder Functions
    // These are placeholders for functionality that would be more complex in a full app.
    
    private func grantDailyCompletionRewards() {
        // In a real app, this would grant a more significant, curated reward.
        let rewardAmount = 100 + (playerLevel * 10)
        currency += rewardAmount
        lastDailyRewards = [.gold(rewardAmount), .rune(1)]
        showDailyRewardBanner = true
    }
    
    private func loadCustomTasks() { /* Logic to load from UserDefaults */ }
    private func unlockNewSpellsIfNeeded() { /* Logic to check player level and unlock spells */ }
    private func cleanupExpiredBuffs() { /* Logic to check expiry dates on buffs */ }
    
    // BUG FIX: This function now tracks all task categories and adds to a master history list.
    private func trackTaskCompletion(task: TaskItem) {
        // Add to the master history list for a complete record.
        let entry = ActivityEntry(description: "Completed: \(task.name)", date: Date())
        completedTasksHistory.append(entry)
        
        // Update the dictionaries used for the SkillDetailView.
        switch task.category {
        case .strength:
            completedStrengthTasks[task.name, default: 0] += 1
            willpower += task.xp // Grant Willpower for completing strength tasks
        case .mind:
            completedMindTasks[task.name, default: 0] += 1
        case .joy:
            completedJoyTasks[task.name, default: 0] += 1
        case .vitality:
            completedVitalityTasks[task.name, default: 0] += 1
        case .awareness:
            completedAwarenessTasks[task.name, default: 0] += 1
        case .flow:
            completedFlowTasks[task.name, default: 0] += 1
        case .finance:
            completedFinanceTasks[task.name, default: 0] += 1
        case .other:
            completedOtherTasks[task.name, default: 0] += 1
        }
    }
    
    private func updateQuestProgress(for category: SkillCategory) { /* Logic to check active quests and update their progress */ }
    
    // BUG FIX: Implemented the logic to accept a quest.
    private func acceptQuest(questId: UUID) {
        if let index = quests.firstIndex(where: { $0.id == questId }) {
            quests[index].status = .active
        }
    }
    
    private func claimQuestReward(questId: UUID) { /* Logic to grant rewards and remove the quest */ }
    private func questProgress(for quest: Quest) -> (current: Double, total: Double) { return (Double(quest.progress), 10.0) } // Example total
    private func equipItem(_ item: Item) { /* Logic to move an item to the equippedGear dictionary */ }
    private func useItem(_ item: Item) { /* Logic to apply a consumable's effect */ }
    private func unequipItem(from slot: EquipmentSlot) { /* Logic to move an item from equippedGear to inventory */ }
    private func calculateTotalBonuses() -> [SkillCategory: Double] { return [:] }
    private func craftItem(_ recipe: Recipe) { /* Logic to consume materials and add the crafted item to inventory */ }
    private func canCraft(_ recipe: Recipe) -> Bool { return true }
    private func castSpell(_ spell: Spell) { /* Logic to apply a spell's effect */ }
    private func timeRemaining(until date: Date) -> String {
        let remaining = date.timeIntervalSince(now)
        if remaining <= 0 { return "Expired" }
        
        let hours = Int(remaining) / 3600
        let minutes = (Int(remaining) % 3600) / 60
        let seconds = Int(remaining) % 60
        
        if hours > 0 {
            return String(format: "%d h %02d m", hours, minutes)
        } else {
            return String(format: "%02d:%02d", minutes, seconds)
        }
    }
    private func hireGuildMember(template: SanctuaryGuildMember) { /* Logic to add a member to the guildMembers array */ }
    private func upgradeGuildMember(memberId: UUID) { /* Logic to increase a member's level */ }
    private func getHireCost(for role: GuildRole) -> Int { return 1000 }
    private func harvestHabit(_ habit: PlantedHabit) { /* Logic to grant the habit's reward */ }
    private func tendTree(_ tree: PlantedTree) { /* Logic to boost a tree's growth */ }
    private func harvestTree(_ tree: PlantedTree) { /* Logic to grant the tree's final reward */ }
    
    // BUG FIX: Implemented the logic to plant a habit seed.
    private func plantHabitSeed(_ seed: HabitSeed) {
        // 1. Check if there's space in the garden.
        guard plantedHabits.count < maxPlantedHabits else {
            // Optionally, show a "Garden is full" message to the user.
            return
        }
        
        // 2. Check if the player has the seed.
        guard let currentCount = habitSeeds[seed], currentCount > 0 else {
            return
        }
        
        // 3. Decrement the seed count or remove it from the dictionary.
        if currentCount > 1 {
            habitSeeds[seed] = currentCount - 1
        } else {
            habitSeeds.removeValue(forKey: seed)
        }
        
        // 4. Create and add the new planted habit.
        let newPlantedHabit = PlantedHabit(seed: seed, plantedAt: Date())
        plantedHabits.append(newPlantedHabit)
    }
    
    // BUG FIX: Implemented the logic to plant a crop.
    private func plantCrop(_ crop: Crop) {
        guard plantedCrops.count < maxPlantedCrops else { return }
        guard let currentCount = cropSeeds[crop], currentCount > 0 else { return }
        
        if currentCount > 1 {
            cropSeeds[crop] = currentCount - 1
        } else {
            cropSeeds.removeValue(forKey: crop)
        }
        
        let newPlantedCrop = PlantedCrop(crop: crop, plantedAt: Date())
        plantedCrops.append(newPlantedCrop)
    }

    // BUG FIX: Implemented the logic to plant a tree.
    private func plantTree(_ tree: Tree) {
        guard plantedTrees.count < maxPlantedTrees else { return }
        guard let currentCount = treeSaplings[tree], currentCount > 0 else { return }
        
        if currentCount > 1 {
            treeSaplings[tree] = currentCount - 1
        } else {
            treeSaplings.removeValue(forKey: tree)
        }
        
        let newPlantedTree = PlantedTree(tree: tree, plantedAt: Date())
        plantedTrees.append(newPlantedTree)
    }
    
    private func openTreasureChest() { /* Logic to grant random loot */ }
    private func syncHealthData() { /* Logic to call the HealthKitManager */ }
    private func grantLoot(_ loot: LootReward) {
        switch loot {
        case .gold(let amount):
            currency += amount
        case .item(let item, let quantity):
            inventory[item, default: 0] += quantity
        case .rune(let amount):
            runes += amount
        // Other cases for seeds, etc. would go here
        default:
            break
        }
    }
    private func saveGuildData() { /* Logic to save guildMembers to UserDefaults */ }
    private func loadGuildData() { /* Logic to load guildMembers from UserDefaults */ }
    
    // NEW: Gymnasium Logic
    private func chiselStatue(amount: Int) {
        guard var statue = currentStatue, !statue.isComplete else { return }
        
        let amountToChisel = min(amount, willpower)
        guard amountToChisel > 0 else { return }
        
        willpower -= amountToChisel
        statue.currentWillpower += amountToChisel
        
        currentStatue = statue
        saveGymnasiumData()
    }
    
    private func completeStatue() {
        guard let statue = currentStatue, statue.isComplete else { return }
        
        // Apply reward
        landmarkAppliedBonuses.insert(statue.reward)
        
        // Show banner
        lastConsumableRewardText = "Statue Complete! Reward: \(statue.reward.description)"
        showConsumableRewardBanner = true
        
        // Move to the next statue
        if let currentIndex = masterStatueList.firstIndex(where: { $0.id == statue.id }),
           currentIndex + 1 < masterStatueList.count {
            currentStatue = masterStatueList[currentIndex + 1]
        } else {
            // Handle case where all statues are complete
            currentStatue = nil
        }
        saveGymnasiumData()
        saveLandmarkData()
    }
}

// MARK: - Add/Manage Task Views (Placeholders)
struct AddTaskView: View {
    @Binding var customTasks: [CustomTask]
    var body: some View { Text("Add Task View") }
}

struct ManageTasksView: View {
    @Binding var customTasks: [CustomTask]
    var body: some View { Text("Manage Tasks View") }
}

// MARK: - *** NEW: Landmark View ***
struct LandmarkView: View {
    let landmark: SanctuaryLandmark
    @Binding var currentStage: Int
    @Binding var contributedMaterials: [Item: Int]
    @Binding var contributedGold: Int
    @Binding var inventory: [Item: Int]
    @Binding var currency: Int
    
    var onContribute: (Item, Int) -> Void
    var onCompleteStage: () -> Void
    
    @State private var contributionAmount: String = ""

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                Text(landmark.name)
                    .font(.largeTitle).bold()
                Text(landmark.description)
                    .font(.subheadline).foregroundColor(.secondary)
                
                Divider()
                
                if currentStage >= landmark.stages.count {
                    Text("The \(landmark.name) is complete!")
                        .font(.title2).bold().foregroundColor(.green)
                        .frame(maxWidth: .infinity, alignment: .center)
                } else {
                    let stage = landmark.stages[currentStage]
                    
                    VStack(alignment: .leading, spacing: 15) {
                        Text("Stage \(stage.stage): Building...")
                            .font(.title2.bold())
                        
                        Text(stage.description)
                            .font(.body)
                        
                        // Gold Contribution
                        VStack(alignment: .leading) {
                            Text("Gold Contribution")
                                .font(.headline)
                            let goldProgress = Double(contributedGold) / Double(stage.requiredGold)
                            ProgressView(value: goldProgress)
                            Text("\(contributedGold) / \(stage.requiredGold) G")
                                .font(.caption)
                            Button("Contribute Gold") {
                                onCompleteStage() // Corrected from contributeToLandmark
                            }
                            .buttonStyle(.bordered)
                            .disabled((stage.requiredGold - contributedGold) <= 0)
                        }
                        .padding()
                        .background(Material.thin)
                        .cornerRadius(10)
                        
                        // Materials Contribution
                        Text("Material Contributions")
                            .font(.headline)
                        ForEach(stage.requiredMaterials.keys.sorted(by: { $0.name < $1.name }), id: \.self) { item in
                            materialContributionRow(item: item, required: stage.requiredMaterials[item]!)
                        }
                        
                        Divider().padding(.vertical)
                        
                        // Completion Button
                        Button(action: onCompleteStage) {
                            Text("Complete Stage \(stage.stage)")
                                .bold()
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(.green)
                        .disabled(!canCompleteStage(stage))
                        
                        Text("Reward: \(stage.reward.description)")
                            .font(.headline)
                            .padding(.top)
                    }
                }
            }
            .padding()
        }
        .navigationTitle(landmark.name)
        .navigationBarTitleDisplayMode(.inline)
    }
    
    @ViewBuilder
    private func materialContributionRow(item: Item, required: Int) -> some View {
        let contributed = contributedMaterials[item] ?? 0
        let progress = Double(contributed) / Double(required)
        
        VStack(alignment: .leading) {
            Text(item.name)
            ProgressView(value: progress)
            Text("\(contributed) / \(required) (You have: \(inventory[item] ?? 0))")
                .font(.caption)
            Button("Contribute") {
                onContribute(item, required - contributed)
            }
            .buttonStyle(.bordered)
            .disabled((required - contributed) <= 0 || (inventory[item] ?? 0) <= 0)
        }
        .padding()
        .background(Material.thin)
        .cornerRadius(10)
    }
    
    private func canCompleteStage(_ stage: LandmarkStage) -> Bool {
        guard contributedGold >= stage.requiredGold else { return false }
        
        for (item, requiredAmount) in stage.requiredMaterials {
            if (contributedMaterials[item] ?? 0) < requiredAmount {
                return false
            }
        }
        
        return true
    }
}


// MARK: - Guild Hall View
struct GuildHallView: View {
    @Binding var guildMembers: [SanctuaryGuildMember]
    @Binding var masterGuildList: [SanctuaryGuildMember]
    @Binding var currency: Int
    
    // Handlers from the main view
    var onHire: (SanctuaryGuildMember) -> Void
    var onUpgrade: (UUID) -> Void
    var getHireCost: (GuildRole) -> Int
    
    // *** NEW: Handlers for specialization and XP ***
    var onAddXP: (UUID, Int) -> Void
    var onSpecialize: (UUID, GuildSpecialization) -> Void
    
    @State private var showSpecializationSheetFor: SanctuaryGuildMember?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                Text("Guild Hall")
                    .font(.largeTitle).bold().padding()

                // Section for Hired Members
                Section(header: Text("Your Guild").font(.title2).bold().padding(.horizontal)) {
                    if guildMembers.isEmpty {
                        Text("Hire members from the list below to begin building your guild.").padding().frame(maxWidth: .infinity).background(Material.thin).cornerRadius(10).padding(.horizontal)
                    } else {
                        ForEach(guildMembers) { member in
                            guildMemberCard(member: member)
                        }
                    }
                }
                
                // Section for Available Recruits
                Section(header: Text("Available for Hire").font(.title2).bold().padding(.horizontal)) {
                    ForEach(masterGuildList.filter { template in !guildMembers.contains(where: { $0.role == template.role }) }) { template in
                        hireableMemberCard(template: template)
                    }
                }
            }
        }
        .navigationTitle("Guild Hall")
        .sheet(item: $showSpecializationSheetFor) { member in
            SpecializationSelectionView(member: member, onSpecialize: { specialization in
                onSpecialize(member.id, specialization)
                showSpecializationSheetFor = nil // Dismiss sheet
            })
        }
    }
    
    @ViewBuilder
    private func guildMemberCard(member: SanctuaryGuildMember) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(member.name).font(.headline.bold())
                Text("(\(member.role.rawValue))").font(.headline).foregroundColor(.secondary)
                Spacer()
                Text("Lvl \(member.level)").font(.headline.bold())
            }
            
            // ** NEW: XP Bar **
            ProgressView(value: Double(member.xp % 100), total: 100)
                .progressViewStyle(LinearProgressViewStyle(tint: .green))
            Text("XP: \(member.xp % 100) / 100")
                .font(.caption)
                .foregroundColor(.secondary)

            Text(member.description).font(.caption).italic()
            
            if let spec = member.specialization {
                Text("Specialization: \(spec.rawValue)")
                    .font(.caption.bold())
                    .foregroundColor(.purple)
            }
            
            Divider()
            
            Text(member.effectDescription(for: member.level)).font(.caption)
            
            HStack {
                Button("Upgrade (\(member.upgradeCost()) G)") {
                    onUpgrade(member.id)
                }
                .buttonStyle(.borderedProminent)
                .tint(.blue)
                .disabled(currency < member.upgradeCost())
                
                Spacer()
                
                // ** NEW: Specialization Button **
                if member.level >= 10 && member.specialization == nil {
                    Button("Specialize!") {
                        showSpecializationSheetFor = member
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(.purple)
                }
            }
            
            // *** NEW: Developer Tools Section ***
            DisclosureGroup("Developer Tools") {
                VStack {
                    Text("Use these buttons to test features without grinding.")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                        .frame(maxWidth: .infinity, alignment: .center)
                    
                    Button("Add 1000 XP") {
                        onAddXP(member.id, 1000)
                    }
                    .buttonStyle(.bordered)
                    .tint(.green)
                }
                .padding(.top)
            }
            .font(.caption)
            .accentColor(.secondary)

        }
        .padding()
        .background(Material.regular)
        .cornerRadius(15)
        .padding(.horizontal)
    }
    
    @ViewBuilder
    private func hireableMemberCard(template: SanctuaryGuildMember) -> some View {
        let cost = getHireCost(template.role)
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(template.name).font(.headline.bold())
                Text("(\(template.role.rawValue))").font(.headline).foregroundColor(.secondary)
            }
            Text(template.description).font(.caption).italic()
            Divider()
            Button("Hire (\(cost) G)") {
                onHire(template)
            }
            .buttonStyle(.borderedProminent)
            .tint(.green)
            .disabled(currency < cost)
            .frame(maxWidth: .infinity)
        }
        .padding()
        .background(Material.regular)
        .cornerRadius(15)
        .padding(.horizontal)
    }
}


// *** NEW: Specialization Selection View ***
struct SpecializationSelectionView: View {
    let member: SanctuaryGuildMember
    var onSpecialize: (GuildSpecialization) -> Void
    
    @Environment(\.dismiss) var dismiss

    var body: some View {
        NavigationView {
            VStack(spacing: 20) {
                Text("Choose a Specialization for \(member.name)")
                    .font(.largeTitle).bold()
                    .multilineTextAlignment(.center)
                
                Text("This choice is permanent!")
                    .font(.headline)
                    .foregroundColor(.red)

                let availableSpecs = getAvailableSpecializations(for: member.role)
                
                if availableSpecs.isEmpty {
                    Text("This guild member has no available specializations at this time.")
                        .foregroundColor(.secondary)
                } else {
                    ForEach(availableSpecs) { spec in
                        Button(action: { onSpecialize(spec) }) {
                            VStack(alignment: .leading, spacing: 8) {
                                Text(spec.rawValue)
                                    .font(.title2.bold())
                                Text(spec.description)
                                    .font(.body)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                            .padding()
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(Color.purple.opacity(0.2))
                            .cornerRadius(10)
                            .foregroundColor(.primary)
                        }
                    }
                }
                
                Spacer()
            }
            .padding()
            .navigationBarItems(trailing: Button("Cancel") { dismiss() })
        }
    }
    
    // Returns the valid specializations based on the member's base role
    private func getAvailableSpecializations(for role: GuildRole) -> [GuildSpecialization] {
        switch role {
        case .gardener:
            return [.botanist]
        case .alchemist:
            return [.transmuter, .elixirMaster]
        default:
            return [] // Forager and GroveKeeper have no specializations for now
        }
    }
}

// MARK: - *** NEW: Expedition Views ***

struct ExpeditionsView: View {
    @Binding var masterExpeditionList: [Expedition]
    @Binding var activeExpeditions: [ActiveExpedition]
    @Binding var guildMembers: [SanctuaryGuildMember]
    @Binding var inventory: [Item: Int]
    @Binding var now: Date
    
    var onLaunch: (Expedition, [SanctuaryGuildMember]) -> Void
    
    @State private var showLaunchSheetFor: Expedition?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                Text("Expedition Board")
                    .font(.largeTitle).bold().padding([.horizontal, .top])

                // Active Expeditions Section
                Section(header: Text("In Progress").font(.title2).bold().padding(.horizontal)) {
                    if activeExpeditions.isEmpty {
                        Text("No expeditions currently active. Choose one from the list below.").padding().frame(maxWidth: .infinity).background(Material.thin).cornerRadius(10).padding(.horizontal)
                    } else {
                        ForEach(activeExpeditions) { activeExpedition in
                            activeExpeditionCard(activeExpedition)
                        }
                    }
                }

                // Available Expeditions Section
                Section(header: Text("Available Expeditions").font(.title2).bold().padding(.horizontal)) {
                    ForEach(masterExpeditionList) { expedition in
                        expeditionCard(expedition)
                    }
                }
            }
            .padding(.vertical)
        }
        .navigationTitle("Expeditions")
        .sheet(item: $showLaunchSheetFor) { expedition in
            ExpeditionLaunchView(
                expedition: expedition,
                guildMembers: $guildMembers,
                inventory: $inventory,
                onLaunch: { party in
                    onLaunch(expedition, party)
                    showLaunchSheetFor = nil
                }
            )
        }
    }
    
    @ViewBuilder
    private func expeditionCard(_ expedition: Expedition) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(expedition.name).font(.headline.bold())
            Text(expedition.location).font(.subheadline).foregroundColor(.secondary)
            Text(expedition.description).font(.caption).italic()
            Divider()
            HStack {
                Label(expedition.difficulty.rawValue.capitalized, systemImage: "shield.lefthalf.filled")
                Spacer()
                Label("\(Int(expedition.duration / 60)) min", systemImage: "clock.fill")
                Spacer()
                Label("\(expedition.minMembers)-\(expedition.maxMembers)", systemImage: "person.2.fill")
            }
            .font(.caption)
            
            Button("Prepare Party") {
                showLaunchSheetFor = expedition
            }
            .buttonStyle(.borderedProminent)
            .tint(.blue)
            .frame(maxWidth: .infinity)
            
        }
        .padding()
        .background(Material.regular)
        .cornerRadius(15)
        .padding(.horizontal)
    }
    
    @ViewBuilder
    private func activeExpeditionCard(_ activeExpedition: ActiveExpedition) -> some View {
        let expedition = masterExpeditionList.first { $0.id == activeExpedition.expeditionId }
        
        VStack(alignment: .leading, spacing: 12) {
            if let expedition = expedition {
                Text(expedition.name).font(.headline.bold())
                
                let progress = max(0, now.timeIntervalSince(activeExpedition.startTime)) / activeExpedition.duration
                ProgressView(value: progress)
                
                HStack {
                    Text("Returning in: \(timeRemaining(until: activeExpedition.endTime))")
                    Spacer()
                    HStack(spacing: -8) {
                        ForEach(activeExpedition.partyMemberIds, id: \.self) { memberId in
                            let member = guildMembers.first { $0.id == memberId }
                            Image(systemName: "person.crop.circle.fill")
                                .foregroundColor(member?.role.color ?? .gray)
                        }
                    }
                }
                .font(.caption)
                
            } else {
                Text("Unknown Expedition")
            }
        }
        .padding()
        .background(Material.regular)
        .cornerRadius(15)
        .padding(.horizontal)
    }
    
    private func timeRemaining(until date: Date) -> String {
        let remaining = date.timeIntervalSince(now)
        if remaining <= 0 { return "Any moment now..." }
        
        let hours = Int(remaining) / 3600
        let minutes = (Int(remaining) % 3600) / 60
        let seconds = Int(remaining) % 60
        
        if hours > 0 {
            return String(format: "%d h %02d m", hours, minutes)
        } else {
            return String(format: "%02d:%02d", minutes, seconds)
        }
    }
}

struct ExpeditionLaunchView: View {
    let expedition: Expedition
    @Binding var guildMembers: [SanctuaryGuildMember]
    @Binding var inventory: [Item: Int]
    var onLaunch: ([SanctuaryGuildMember]) -> Void
    
    @State private var selectedMemberIDs = Set<UUID>()
    @Environment(\.dismiss) var dismiss
    
    var body: some View {
        NavigationView {
            VStack(alignment: .leading, spacing: 20) {
                Text("Form Party for")
                    .font(.title2)
                Text(expedition.name)
                    .font(.largeTitle.bold())
                
                Text("Select \(expedition.minMembers) to \(expedition.maxMembers) members for this expedition.")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                
                if let required = expedition.requiredRoles {
                    Text("Required Roles: \(required.map { $0.rawValue }.joined(separator: ", "))")
                        .font(.headline)
                        .foregroundColor(.orange)
                }
                
                // Member Selection List
                List(guildMembers.filter { !$0.isOnExpedition }) { member in
                    Button(action: { toggleSelection(member.id) }) {
                        HStack {
                            Image(systemName: selectedMemberIDs.contains(member.id) ? "checkmark.circle.fill" : "circle")
                                .foregroundColor(selectedMemberIDs.contains(member.id) ? .green : .secondary)
                            Text("\(member.name) (Lvl \(member.level) \(member.role.rawValue))")
                            Spacer()
                        }
                    }
                    .disabled(selectedMemberIDs.count >= expedition.maxMembers && !selectedMemberIDs.contains(member.id))
                }
                
                Spacer()
                
                Button(action: {
                    let party = guildMembers.filter { selectedMemberIDs.contains($0.id) }
                    onLaunch(party)
                }) {
                    Text("Launch Expedition")
                        .bold()
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .tint(.green)
                .disabled(!isPartyValid())
            }
            .padding()
            .navigationBarItems(leading: Button("Cancel") { dismiss() })
            .navigationBarTitleDisplayMode(.inline)
        }
    }
    
    private func toggleSelection(_ id: UUID) {
        if selectedMemberIDs.contains(id) {
            selectedMemberIDs.remove(id)
        } else {
            if selectedMemberIDs.count < expedition.maxMembers {
                selectedMemberIDs.insert(id)
            }
        }
    }
    
    private func isPartyValid() -> Bool {
        let count = selectedMemberIDs.count
        guard count >= expedition.minMembers && count <= expedition.maxMembers else {
            return false
        }
        
        if let requiredRoles = expedition.requiredRoles {
            let party = guildMembers.filter { selectedMemberIDs.contains($0.id) }
            let partyRoles = Set(party.map { $0.role })
            for requiredRole in requiredRoles {
                if !partyRoles.contains(requiredRole) {
                    return false
                }
            }
        }
        
        return true
    }
}

extension GuildRole {
    var color: Color {
        switch self {
        case .forager: return .green
        case .gardener: return .brown
        case .groveKeeper: return .teal
        case .alchemist: return .purple
        }
    }
}

// MARK: - NEW: Obsidian Gymnasium View
struct ObsidianGymnasiumView: View {
    @Binding var willpower: Int
    @Binding var currentStatue: Statue?
    var onChisel: (Int) -> Void
    var onComplete: () -> Void
    
    @State private var repsToAdd: String = ""
    
    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                Text("Obsidian Gymnasium")
                    .font(.largeTitle).bold()
                    .multilineTextAlignment(.center)
                
                Text("Your willpower shapes the stone.")
                    .font(.subheadline).foregroundColor(.secondary)
                
                Text("Willpower: \(willpower)")
                    .font(.title2.bold())
                    .foregroundColor(.purple)
                
                if let statue = currentStatue {
                    statueProgressView(statue: statue)
                } else {
                    Text("You have carved all the statues! Your strength is legendary.")
                        .font(.headline)
                        .padding()
                }
            }
            .padding()
        }
        .navigationTitle("Obsidian Gymnasium")
    }
    
    @ViewBuilder
    private func statueProgressView(statue: Statue) -> some View {
        VStack(spacing: 15) {
            Text(statue.name)
                .font(.title.bold())
            
            // Visual representation of the statue
            Image(systemName: "person.fill")
                .resizable()
                .scaledToFit()
                .frame(height: 200)
                .foregroundColor(.gray.opacity(0.5))
                .overlay(
                    // This overlay reveals the statue as progress is made
                    Image(systemName: "person.fill")
                        .resizable()
                        .scaledToFit()
                        .foregroundColor(.black)
                        .clipShape(Rectangle().offset(y: 200 * (1 - CGFloat(statue.progress))))
                )
                .animation(.easeInOut, value: statue.progress)

            
            ProgressView(value: statue.progress)
                .progressViewStyle(LinearProgressViewStyle(tint: .purple))
                .scaleEffect(x: 1, y: 2.5, anchor: .center)

            Text("\(statue.currentWillpower) / \(statue.requiredWillpower) Willpower")
                .font(.caption)
            
            if statue.isComplete {
                Button("Claim Reward & Start Next Statue") {
                    onComplete()
                }
                .buttonStyle(.borderedProminent)
                .tint(.green)
            } else {
                tokenInputView
            }
        }
    }
    
    private var tokenInputView: some View {
        VStack {
            Text("Log your workout reps to gain Willpower and chisel the statue.")
                .font(.caption)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.bottom, 5)
            
            HStack {
                TextField("Enter Reps (e.g., 10)", text: $repsToAdd)
                    .keyboardType(.numberPad)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
                
                Button("Add Willpower") {
                    if let reps = Int(repsToAdd) {
                        willpower += reps
                        repsToAdd = ""
                    }
                }
                .buttonStyle(.bordered)
            }
            
            Button("Chisel with Willpower") {
                onChisel(willpower)
            }
            .buttonStyle(.borderedProminent)
            .tint(.purple)
            .disabled(willpower <= 0)
        }
    }
}
