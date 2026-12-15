import Foundation

struct Idea: Identifiable {
    let id: String
    let title: String
    let minutes: Int
    let events: [Event]
    let ingredients: String?
    let steps: [String]

    var choice: Choice { Choice(title: title, ideaID: id) }

    private init(_ id: String, _ title: String, _ minutes: Int, events: [Event] = [],
                 ingredients: String? = nil, _ steps: [String]) {
        self.id = id
        self.title = title
        self.minutes = minutes
        self.events = events
        self.ingredients = ingredients
        self.steps = steps
    }

    static let workouts: [Idea] = [
        Idea("stair", "Stairs & steady legs", 20, events: [.stairs, .hose], [
            "Walk on level ground for 5 minutes to warm up.",
            "Alternate 1 minute of easy, unweighted stairs with 1 minute of flat walking. Repeat 5 times. A low, stable step works too.",
            "Walk slowly for 5 minutes to cool down."
        ]),
        Idea("grip", "Carry & grip", 25, events: [.carry, .rescue, .hose], [
            "Warm up with 5 minutes of walking and shoulder circles.",
            "Walk for 30 seconds with a light dumbbell in each hand, then set them down and rest for 1 minute. Repeat 4 times.",
            "Do 3 rounds of 8 light dumbbell rows per side and 8 chair squats. Rest 1 minute between rounds.",
            "Finish with an easy 5-minute walk."
        ]),
        Idea("upper", "Push, pull & reach", 25, events: [.ladder, .ceiling, .entry], [
            "Warm up for 5 minutes with an easy walk and gentle arm circles.",
            "Do 3 rounds of 6 wall push-ups, 8 supported dumbbell rows per side and 6 unweighted overhead reaches. Rest a minute between rounds.",
            "Try 2 sets of 8 slow sit-to-stands. Rest as needed.",
            "Walk slowly and relax your shoulders for 5 minutes."
        ]),
        Idea("core", "Low & steady", 18, events: [.search, .rescue], [
            "Walk for 5 minutes. Gently circle your wrists and shoulders.",
            "On a mat, reach opposite arm and leg from hands and knees. Do 5 slow reaches on each side.",
            "Crawl 10 ft on hands and knees in a clear, well-lit space. Stand and walk easily for 1 minute. Repeat the reaches and crawl for 3 rounds in total.",
            "Cool down with a 5-minute walk."
        ]),
        Idea("hills", "Hill walk", 30, events: [.stairs, .search], [
            "Walk at an easy pace for 5 minutes on level ground.",
            "Alternate 2 minutes on a gentle incline with 3 minutes of comfortable flat walking. Repeat 4 times.",
            "Walk slowly for 5 minutes."
        ]),
        Idea("circuit", "Station circuit", 24, events: [.carry, .stairs, .ceiling, .rescue], [
            "Start with 5 minutes of easy walking.",
            "Do 6 step-ups per leg on a low step, 6 wall push-ups and 8 light rows per side.",
            "Carry two light weights for 20 seconds. Rest 90 seconds, then repeat the circuit twice more if comfortable.",
            "Take a 5-minute cool-down walk."
        ]),
        Idea("recovery", "Easy mobility walk", 15, events: [.stairs, .search], [
            "Walk at a relaxed pace for 5 minutes.",
            "Take 5 minutes for gentle ankle circles, shoulder rolls and slow standing marches with support.",
            "Finish with 5 minutes of easy walking."
        ])
    ]

    static let meals: [Idea] = [
        Idea("bowl", "Sunrise rice bowls", 15,
             ingredients: "2 cups cooked brown rice, 1 cup cooked broccoli, 2 hard-boiled eggs, 1 carrot, 1 avocado and 1 lime.", [
                "Divide the rice and broccoli between two containers. Add the grated carrot and halved eggs.",
                "Pack lime wedges separately. Slice the avocado and squeeze over the lime just before eating."
             ]),
        Idea("oats", "Berry overnight oats", 10,
             ingredients: "1 cup rolled oats, 1 cup milk of choice, ½ cup yogurt, 1 cup berries and a pinch of cinnamon.", [
                "Divide oats, milk, yogurt and cinnamon between two lidded jars. Stir well.",
                "Top with berries, cover and refrigerate overnight."
             ]),
        Idea("wrap", "Crunchy hummus wraps", 10,
             ingredients: "2 large tortillas, ½ cup hummus, 1 cup drained chickpeas, ½ cucumber, 1 carrot, lettuce and lemon.", [
                "Mash the chickpeas with a squeeze of lemon. Cut cucumber and carrot into thin sticks.",
                "Spread hummus on each tortilla, layer lettuce and chickpeas, add the vegetables and roll tightly. Pack wet ingredients separately for later assembly."
             ]),
        Idea("chili", "Firehouse bean chili", 25,
             ingredients: "1 can drained black beans, 1 can diced tomatoes, 1 cup frozen corn, ½ onion, 1 tsp oil and 1 tsp mild chili powder.", [
                "Dice the onion and soften it in oil in a saucepan over medium heat for 5 minutes.",
                "Stir in beans, tomatoes, corn and chili powder. Bring to a simmer and cook for 15 minutes, stirring occasionally. Divide into two shallow containers."
             ]),
        Idea("pasta", "Lemon pesto pasta", 20,
             ingredients: "4 oz dry pasta, 1 cup frozen peas, 1 cup drained white beans, 2 tbsp pesto and ½ lemon.", [
                "Cook the pasta and peas according to their packages. Drain.",
                "Toss with white beans, pesto and lemon juice. Portion into two containers."
             ]),
        Idea("tacos", "Sweet potato tacos", 30,
             ingredients: "1 large sweet potato, 1 tsp oil, 1 cup drained black beans, 4 corn tortillas, ½ cup salsa and shredded cabbage.", [
                "Heat the oven to 425°F. Cut sweet potato into small cubes, toss with oil and roast until tender, about 25 minutes.",
                "Divide the potato and beans between two containers. Pack tortillas, cabbage and salsa separately and assemble when ready."
             ]),
        Idea("yogurt", "Apple crunch jars", 8,
             ingredients: "2 cups plain yogurt, 1 apple, ½ cup granola, 2 tbsp sunflower seeds and cinnamon.", [
                "Dice the apple. Layer yogurt and apple in two jars and dust with cinnamon.",
                "Keep the granola and seeds in separate little containers until serving."
             ]),
        Idea("quinoa", "Garden quinoa boxes", 12,
             ingredients: "2 cups cooked quinoa, 1 cup drained chickpeas, 1 cucumber, 1 cup cherry tomatoes, 2 tbsp olive oil, parsley and lemon.", [
                "Dice the cucumber, halve tomatoes and chop the parsley. Toss with quinoa and chickpeas.",
                "Divide between two boxes. Shake lemon juice with olive oil in a small jar and dress when serving."
             ])
    ]
}
