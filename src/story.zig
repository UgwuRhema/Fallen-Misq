const core = @import("core.zig");

pub const LineKind = enum(u8) {
    say,
    narration,
    thought,
    verse,
};

pub const Backdrop = enum(u8) {
    world,
    black,
    court,
    dawn,
};

pub const Line = struct {
    speaker: core.Speaker = .narrator,
    text: []const u8 = "",
    kind: LineKind = .say,
    verse: core.VerseId = .psalm23,
};

pub const Scene = struct {
    lines: []const Line,
    backdrop: Backdrop = .world,
    music: core.MusicTrack = .none,
};

fn say(speaker: core.Speaker, text: []const u8) Line {
    return .{ .speaker = speaker, .text = text, .kind = .say };
}
fn narr(text: []const u8) Line {
    return .{ .speaker = .narrator, .text = text, .kind = .narration };
}
fn thought(text: []const u8) Line {
    return .{ .speaker = .eliab, .text = text, .kind = .thought };
}
fn verse(id: core.VerseId) Line {
    return .{ .speaker = .narrator, .kind = .verse, .verse = id };
}

const intro_lines = [_]Line{
    narr("The kingdom of Lorn remembers the fall of Misq in a single line of its histories: 'A rebel house, erased.'"),
    narr("It does not remember the child who survived."),
    narr("In the hold of Kael Vane, that child is called Eliab. Slave. Stable hand. Keeper of a name no one speaks."),
    thought("Twenty years old, and I have never seen the gate open from the outside."),
    narr("Before dawn, he reads by a candle stub. The book is old, stolen, and worth more than his life."),
    verse(.psalm23),
    say(.eliab, "The LORD is my shepherd. I shall not want."),
    narr("The candle dies. Morning comes anyway."),
    thought("One day, Lord. One day I will walk out of this place."),
};

const mara_lines = [_]Line{
    say(.mara, "You read again in the dark. One day the master will catch you."),
    say(.eliab, "Then I will have read enough to die full."),
    say(.mara, "Do not joke about dying, boy. The Word is a lamp, not a shroud."),
    say(.eliab, "Mara... why did you give it to me?"),
    say(.mara, "Because you are not the only one who has been praying in this house."),
    say(.mara, "Keep it hidden. And when the fear comes, and it will, do not let it speak louder than the Book."),
    verse(.psalm119_105),
    narr("She presses the worn Bible into his hands. It is the only thing in the hold that no one has ever taken from him."),
    say(.eliab, "Thank you."),
    say(.mara, "Thank the Lord. I am only the shelf."),
};

const grim_lines = [_]Line{
    say(.grim, "You. The master wants the yard fit for his guests. Well, woodpile, stable. Move."),
    say(.eliab, "Yes, overseer."),
    say(.grim, "And keep your eyes down. The Morvane riders arrive at dusk. One wrong look and I will have your hide."),
    thought("Morvane. The name the master spits when he thinks no one hears."),
    say(.grim, "Why are you still standing here?"),
};

const night_lines = [_]Line{
    narr("Night falls. The guests have come and gone. Eliab sleeps with the Bible under his straw."),
    narr("A boot kicks the door open."),
    say(.guard, "On your feet, slave. The master wants you."),
    say(.eliab, "What have I done?"),
    say(.guard, "Nothing. That is the problem. You were supposed to be nobody."),
    thought("Mara's warning. The Morvane riders. They know."),
    say(.guard, "Bind him."),
    narr("The rope touches his wrist. The old brand beneath it, a fallen star, burns cold."),
    verse(.psalm27_1),
    say(.eliab, "The LORD is my light and my salvation. Whom shall I fear?"),
    narr("He drives his elbow into the guard's throat, seizes the man's blade, and runs."),
    say(.eliab, "I am not nobody."),
};

const escape_lines = [_]Line{
    narr("The south gate stands open, but Vane waits beneath the arch, sword drawn."),
    say(.vane, "You have cost me three good men and a great deal of quiet."),
    say(.eliab, "You kept me in chains."),
    say(.vane, "I kept you alive. There is a difference, though I doubt a stable boy can see it."),
    say(.eliab, "Then kill me and be done."),
    say(.vane, "No. You are not ready. But they are coming, and I cannot hide you any longer."),
    say(.eliab, "Who is coming?"),
    say(.vane, "Run to the Ashwood. Find the ruined chapel. And whatever you do, do not let them take the girl."),
    say(.eliab, "What girl?"),
    narr("Vane lowers his sword. For the first time, Eliab sees fear in the master's eyes."),
    say(.vane, "Go."),
    verse(.exodus14_14),
    narr("Eliab runs. Behind him, the gate closes like a jaw."),
};

const anselm_lines = [_]Line{
    narr("The ruined chapel leans against the forest like a broken rib."),
    say(.anselm, "Peace, son. Or whatever peace a man with a stolen sword can carry."),
    say(.eliab, "You are a priest?"),
    say(.anselm, "A brother of the old order. The last, I think. You have the mark of Misq on your wrist."),
    say(.eliab, "I have a brand from the master's iron."),
    say(.anselm, "No. That is no brand. That is a name. The house of Misq fell twenty years ago, but its line did not."),
    say(.eliab, "I am a slave."),
    say(.anselm, "So was Israel in Egypt. God is fond of freeing slaves."),
    say(.eliab, "Vane said to find you. He said not to let them take the girl."),
    say(.anselm, "The girl is Princess Amara. The King has promised her to Darius Morvane. The Morvanes do not want a bride. They want her blood."),
    say(.eliab, "For what?"),
    say(.anselm, "To wake the Pale Crown. An old hunger buried beneath the capital. Her line carries the Dawnfire. Yours carries the seal that can bind it."),
    say(.eliab, "I do not know how to bind anything."),
    say(.anselm, "You will learn. First, the bandits east of here have taken the north road. Clear them. A man who cannot guard a road cannot guard a princess."),
    verse(.ephesians6_11),
    say(.anselm, "Put on the whole armour of God. The sword is only the smallest part."),
};

const bandit_lines = [_]Line{
    narr("Rook falls. The road to Vane's Keep lies open."),
    verse(.psalm46_1),
    thought("One step closer. One step closer to the truth."),
};

const keep_lines = [_]Line{
    narr("Vane's Keep rises out of the fog, black against a bruised sky."),
    say(.eliab, "You knew. All those years, you knew what I was."),
    verse(.psalm23),
    narr("The gate is open. The master is waiting."),
};

const vane_intro_lines = [_]Line{
    say(.vane, "You found the priest. I wondered if you would."),
    say(.eliab, "You lied to me."),
    say(.vane, "I told you nothing. There is a difference."),
    say(.eliab, "You let them whip me. Starve me. Call me less than a dog."),
    say(.vane, "And you lived. The Morvanes have hunted the line of Misq for twenty years. A prince in a palace is a target. A slave in a stable is invisible."),
    say(.eliab, "You could have told me."),
    say(.vane, "You would have died trying to be a hero at twelve. I needed you to survive long enough to become one."),
    say(.eliab, "You do not get to decide what I become."),
    say(.vane, "No. But I can decide whether you leave this courtyard alive. Show me the seal is more than a scar."),
    narr("Vane draws his sword."),
};

const vane_defeat_lines = [_]Line{
    narr("Vane drops to one knee. His sword rings against the stone."),
    say(.vane, "You have grown."),
    say(.eliab, "Stay down."),
    say(.vane, "The Morvanes... they have her. The wedding is a lie. At moonrise they will take her to the sanctum beneath the manor and open her veins."),
    say(.eliab, "You expect me to believe you?"),
    say(.vane, "No. I expect you to hate me. That is fair. But hate me after you save her."),
    say(.eliab, "Why? Why her?"),
    say(.vane, "Because I failed Misq. I was a knight of your father's guard when the Morvanes burned it. I carried you out. I hid you in the only place they would never look: under their own boot."),
    say(.eliab, "You made me a slave."),
    say(.vane, "I made you a survivor. It was not justice. It was fear. I am sorry."),
    narr("An arrow hisses from the dark. Then another. Morvane assassins spill over the wall."),
    say(.vane, "Go! The capital! Find Lys, the princess's handmaid, before the bells, go!"),
    narr("Vane takes the next arrow in his chest. He falls before Eliab can reach him."),
    say(.eliab, "No. No, get up. GET UP."),
    say(.vane, "Eliab... the seal. You are... the seal..."),
    verse(.matthew5_44),
    say(.eliab, "I forgive you. Do you hear me? I forgive you."),
    narr("Vane's hand slackens. The assassins close in."),
    verse(.john15_13),
    say(.eliab, "I will not let your fear be the end of me."),
};

const capital_lines = [_]Line{
    narr("Lorn's capital is a city of bells and gold leaf, built over the bones of older things."),
    narr("Beneath the wedding banners, the poor still beg. The guards still watch. The Morvane sigil hangs above every door."),
    thought("Vane's blood is still on my hands. I keep waiting to feel sorry for him. I keep waiting to feel anything but the road."),
    verse(.proverbs3_5),
    say(.eliab, "I do not know the way. But I know the One who does."),
    narr("Somewhere in the city, a princess is waiting. Somewhere beneath it, a crown is waking."),
};

const rumor_lines = [_]Line{
    say(.crier, "Hear ye! By order of King Aldric, the Lady Amara weds Darius Morvane at moonrise! Let the bells ring!"),
    say(.eliab, "Moonrise. Tonight."),
    say(.crier, "Move along, lad. You look like you have seen a ghost."),
    say(.eliab, "Worse. I have seen a wedding."),
};

const lys_lines = [_]Line{
    say(.lys, "You are the one. The stable boy from Vane's hold."),
    say(.eliab, "How do you know that?"),
    say(.lys, "Vane sent word before he died. I am Lys, the princess's handmaid. Amara is not being married. She is being prepared."),
    say(.eliab, "Prepared for what?"),
    say(.lys, "The Morvanes have a chapel below the manor. At moonrise, Lord Morvane will open her blood and wake the Pale Crown. The King thinks it is a wedding rite. He is a fool, but not a monster. He does not know."),
    say(.eliab, "How do I get in?"),
    say(.lys, "The servant gate. I stole a token. There is a ball tonight. The guards will be drunk on wine and importance."),
    say(.eliab, "And Amara?"),
    say(.lys, "She has been praying since they took her. She does not know you. But she knows someone is coming."),
    verse(.psalm34_18),
    say(.lys, "Find her in the east wing. Then get her out before the bells."),
    say(.eliab, "And if I fail?"),
    say(.lys, "Then I will have to find another slave with a stolen sword. Do not make me."),
};

const manor_lines = [_]Line{
    narr("The Morvane manor smells of wax, roses, and something older beneath the perfume."),
    thought("The servant's token buys me a door. It will not buy me a way out."),
    verse(.psalm56_3),
    narr("Above, the ballroom hums with viols. Below, something waits."),
};

const amara_lines = [_]Line{
    say(.amara, "You are not one of them."),
    say(.eliab, "No, my lady."),
    say(.amara, "Then you are either very brave or very lost."),
    say(.eliab, "Both. Your handmaid sent me. We have to leave before moonrise."),
    say(.amara, "The door is warded. Lord Morvane's blood keeps it sealed."),
    say(.eliab, "I have a sword."),
    say(.amara, "That is not a ward."),
    narr("Eliab lifts his wrist. The fallen star burns white."),
    say(.amara, "Misq. You are of the fallen house."),
    say(.eliab, "I am a slave."),
    say(.amara, "So was Moses. So was David before the crown. God does not measure a man by the door he was born behind."),
    say(.eliab, "The seal on the door. Can you break it?"),
    say(.amara, "I have been praying for a key. I did not expect one with a sword."),
    narr("She takes his hand. The ward parts like breath on glass."),
    verse(.corinthians13),
    say(.amara, "What is your name?"),
    say(.eliab, "Eliab."),
    say(.amara, "Then let us go, Eliab. And try not to get us killed before I have thanked you."),
};

const darius_lines = [_]Line{
    say(.darius, "The little princess and her stable rat. How romantic."),
    say(.amara, "Darius. Let us pass."),
    say(.darius, "I would, but the altar is already prepared. Father is very particular about his sacrifices."),
    say(.eliab, "You would kill her for a crown?"),
    say(.darius, "I would kill her for a kingdom. The Pale Crown does not care whose blood opens the door."),
    say(.amara, "You are a coward."),
    say(.darius, "I am a Morvane. Courage is for men who have nothing to lose."),
    say(.eliab, "Then you have already lost."),
    verse(.psalm118_6),
};

const darius_defeat_lines = [_]Line{
    say(.darius, "You... cannot stop him. The crown is already awake."),
    say(.amara, "Then we will put it back to sleep."),
    narr("Darius falls. The ballroom doors burst open. Beyond them, the crypt stairs descend into red light."),
    verse(.psalm27_1),
};

const crypt_lines = [_]Line{
    narr("The stairs go down farther than the manor has any right to go."),
    say(.amara, "I can hear it. Like a heartbeat under the stone."),
    say(.eliab, "Stay behind me."),
    say(.amara, "I will pray."),
    say(.eliab, "That is better than a sword."),
    verse(.psalm23),
    narr("They descend into the dark. The door closes behind them."),
};

const morvane_lines = [_]Line{
    say(.morvane, "The fallen star of Misq, come at last. I wondered if Vane would ever let you grow teeth."),
    say(.eliab, "Your son is dead."),
    say(.morvane, "I have other sons. I have had a hundred years to make them."),
    say(.amara, "Let them go, Lord Morvane. This ends here."),
    say(.morvane, "It ends when the Crown wakes. You carry the Dawnfire, child. Your blood is the key. His blood is the lock. I need only turn both."),
    say(.eliab, "You will not touch her."),
    say(.morvane, "You quote courage like a verse you memorized. Let us see if it holds when the fire comes."),
    verse(.timothy1_7),
    say(.eliab, "For God hath not given us the spirit of fear; but of power, and of love, and of a sound mind."),
    say(.morvane, "Then let me give you something to fear."),
};

const morvane_defeat_lines = [_]Line{
    say(.morvane, "You... are only... a slave..."),
    say(.eliab, "No. I am a son of the living God. And you are a man in a robe."),
    narr("The Pale Crown cracks. The red light dies. Amara's prayer fills the chamber like dawn."),
    verse(.isaiah53_5),
    say(.amara, "It is over."),
    say(.eliab, "No. The King is still above."),
};

const king_lines = [_]Line{
    narr("They climb from the crypt to find the King waiting in the ruined ballroom, surrounded by his guard."),
    say(.aldric, "You have killed a lord of Lorn and broken a holy rite."),
    say(.eliab, "It was a sacrifice, Your Majesty. Not a rite."),
    say(.aldric, "The Morvanes brought order. Gold. Ships. You brought a sword and a dead man's blood to my daughter's wedding."),
    say(.amara, "Father. They meant to kill me."),
    say(.aldric, "You are confused. The Morvanes are... were... our allies."),
    say(.eliab, "Your Majesty, I have no crown. No name. No claim. But I know what I saw. And I know what your daughter has endured."),
    say(.aldric, "A slave. You would have me call a slave my son?"),
    say(.eliab, "I would not ask it. I ask only that you love her enough to listen."),
    verse(.micah6_8),
    say(.aldric, "The law is the law. She will marry within the nobility, or she will not marry at all."),
    say(.amara, "Then I will not marry at all."),
    say(.aldric, "Amara."),
    say(.amara, "You sold me to a family that wanted my blood. Eliab came for me when no one else did. I will not trade one cage for another."),
    say(.aldric, "If you leave, you leave with nothing."),
    say(.amara, "Then I leave with everything that matters."),
    say(.eliab, "Your Majesty... I forgive you. I do not know if that means anything to a king."),
    say(.aldric, "Get out of my sight."),
    narr("They walk out together, past the guards, past the bells, into the gray morning."),
};

const ending_lines = [_]Line{
    narr("They did not ride to a palace. They rode north, toward the ruins of Misq, with a stolen horse and a bag of bread."),
    say(.amara, "You gave up a kingdom."),
    say(.eliab, "I never had one. You gave up one."),
    say(.amara, "It was never mine. It was my father's fear dressed in silk."),
    say(.eliab, "Where will we go?"),
    say(.amara, "Wherever the Lord leads. Ruth said it better than I can."),
    verse(.ruth1_16),
    narr("Behind them, Lorn's bells rang for a wedding that never happened. Ahead, the road was long, and the morning was new."),
    verse(.lamentations3_22),
    say(.eliab, "Amara."),
    say(.amara, "Yes?"),
    say(.eliab, "I have no crown. I have no name. But I have a sword, a Bible, and a reason to use both."),
    say(.amara, "That is more than most kings."),
    narr("And in the ruins of a fallen house, two exiles began to build something the histories would not know how to name."),
    narr("Not a kingdom. Not yet."),
    verse(.ecclesiastes3_1),
};

pub fn scene(id: core.SceneId) Scene {
    return switch (id) {
        .intro => .{ .lines = &intro_lines, .backdrop = .world, .music = .estate },
        .mara_gift => .{ .lines = &mara_lines },
        .grim_tasks => .{ .lines = &grim_lines },
        .night_arrest => .{ .lines = &night_lines },
        .estate_escape => .{ .lines = &escape_lines },
        .anselm_meet => .{ .lines = &anselm_lines },
        .bandit_cleared => .{ .lines = &bandit_lines },
        .keep_approach => .{ .lines = &keep_lines, .music = .keep },
        .vane_intro => .{ .lines = &vane_intro_lines, .music = .boss },
        .vane_defeat => .{ .lines = &vane_defeat_lines },
        .capital_arrive => .{ .lines = &capital_lines, .music = .capital },
        .capital_rumor => .{ .lines = &rumor_lines },
        .lys_meet => .{ .lines = &lys_lines },
        .manor_enter => .{ .lines = &manor_lines, .music = .manor },
        .amara_meet => .{ .lines = &amara_lines },
        .darius_intro => .{ .lines = &darius_lines, .music = .boss },
        .darius_defeat => .{ .lines = &darius_defeat_lines },
        .crypt_descent => .{ .lines = &crypt_lines },
        .morvane_intro => .{ .lines = &morvane_lines, .music = .boss },
        .morvane_defeat => .{ .lines = &morvane_defeat_lines },
        .king_refusal => .{ .lines = &king_lines, .backdrop = .court, .music = .ending },
        .ending => .{ .lines = &ending_lines, .backdrop = .dawn, .music = .ending },
    };
}

pub fn speakerName(s: core.Speaker) []const u8 {
    return switch (s) {
        .narrator => "",
        .eliab => "Eliab",
        .vane => "Kael Vane",
        .mara => "Old Mara",
        .grim => "Overseer Grim",
        .anselm => "Brother Anselm",
        .amara => "Princess Amara",
        .aldric => "King Aldric",
        .morvane => "Lord Morvane",
        .darius => "Darius Morvane",
        .lys => "Lys",
        .guard => "Vane Guard",
        .voice => "A Still Small Voice",
        .crier => "Town Crier",
        .beggar => "Beggar",
    };
}

pub fn speakerColor(s: core.Speaker) core.Color {
    return switch (s) {
        .narrator => core.rgba(198, 186, 158, 255),
        .eliab => core.rgba(232, 188, 102, 255),
        .vane => core.rgba(137, 172, 201, 255),
        .mara => core.rgba(166, 190, 142, 255),
        .grim => core.rgba(193, 133, 99, 255),
        .anselm => core.rgba(224, 216, 190, 255),
        .amara => core.rgba(230, 157, 146, 255),
        .aldric => core.rgba(187, 154, 212, 255),
        .morvane => core.rgba(209, 96, 102, 255),
        .darius => core.rgba(193, 112, 130, 255),
        .lys => core.rgba(125, 198, 190, 255),
        .guard => core.rgba(168, 168, 172, 255),
        .voice => core.rgba(235, 222, 170, 255),
        .crier => core.rgba(219, 199, 118, 255),
        .beggar => core.rgba(174, 150, 122, 255),
    };
}

pub fn speakerChar(s: core.Speaker) core.CharId {
    return switch (s) {
        .eliab => .eliab,
        .vane => .vane,
        .mara => .mara,
        .grim => .grim,
        .anselm => .anselm,
        .amara => .amara,
        .aldric => .aldric,
        .morvane => .morvane,
        .darius => .darius,
        .lys => .lys,
        .guard => .guard,
        .crier => .crier,
        .beggar => .beggar,
        .narrator, .voice => .eliab,
    };
}

pub const Verse = struct {
    reference: []const u8,
    text: []const u8,
    label: []const u8,
};

pub fn verseData(id: core.VerseId) Verse {
    return switch (id) {
        .psalm23 => .{
            .reference = "Psalm 23:1-4",
            .label = "The Shepherd's Psalm",
            .text = "The LORD is my shepherd; I shall not want. He maketh me to lie down in green pastures: he leadeth me beside the still waters. He restoreth my soul: he leadeth me in the paths of righteousness for his name's sake. Yea, though I walk through the valley of the shadow of death, I will fear no evil: for thou art with me; thy rod and thy staff they comfort me.",
        },
        .psalm27_1 => .{
            .reference = "Psalm 27:1",
            .label = "Light and Salvation",
            .text = "The LORD is my light and my salvation; whom shall I fear? the LORD is the strength of my life; of whom shall I be afraid?",
        },
        .psalm46_1 => .{
            .reference = "Psalm 46:1",
            .label = "A Present Help",
            .text = "God is our refuge and strength, a very present help in trouble.",
        },
        .psalm46_10 => .{
            .reference = "Psalm 46:10",
            .label = "Be Still",
            .text = "Be still, and know that I am God: I will be exalted among the heathen, I will be exalted in the earth.",
        },
        .psalm119_105 => .{
            .reference = "Psalm 119:105",
            .label = "A Lamp Unto My Feet",
            .text = "Thy word is a lamp unto my feet, and a light unto my path.",
        },
        .psalm34_18 => .{
            .reference = "Psalm 34:18",
            .label = "Near to the Brokenhearted",
            .text = "The LORD is nigh unto them that are of a broken heart; and saveth such as be of a contrite spirit.",
        },
        .isaiah41_10 => .{
            .reference = "Isaiah 41:10",
            .label = "Fear Thou Not",
            .text = "Fear thou not; for I am with thee: be not dismayed; for I am thy God: I will strengthen thee; yea, I will help thee; yea, I will uphold thee with the right hand of my righteousness.",
        },
        .isaiah53_5 => .{
            .reference = "Isaiah 53:5",
            .label = "By His Stripes",
            .text = "But he was wounded for our transgressions, he was bruised for our iniquities: the chastisement of our peace was upon him; and with his stripes we are healed.",
        },
        .philippians4_13 => .{
            .reference = "Philippians 4:13",
            .label = "Strength in Christ",
            .text = "I can do all things through Christ which strengtheneth me.",
        },
        .romans8_28 => .{
            .reference = "Romans 8:28",
            .label = "All Things Together",
            .text = "And we know that all things work together for good to them that love God, to them who are the called according to his purpose.",
        },
        .romans12_19 => .{
            .reference = "Romans 12:19",
            .label = "Vengeance Is Mine",
            .text = "Dearly beloved, avenge not yourselves, but rather give place unto wrath: for it is written, Vengeance is mine; I will repay, saith the Lord.",
        },
        .ephesians6_11 => .{
            .reference = "Ephesians 6:11",
            .label = "The Whole Armour",
            .text = "Put on the whole armour of God, that ye may be able to stand against the wiles of the devil.",
        },
        .timothy1_7 => .{
            .reference = "2 Timothy 1:7",
            .label = "Power, Love, and a Sound Mind",
            .text = "For God hath not given us the spirit of fear; but of power, and of love, and of a sound mind.",
        },
        .proverbs3_5 => .{
            .reference = "Proverbs 3:5-6",
            .label = "Trust in the LORD",
            .text = "Trust in the LORD with all thine heart; and lean not unto thine own understanding. In all thy ways acknowledge him, and he shall direct thy paths.",
        },
        .matthew5_44 => .{
            .reference = "Matthew 5:44",
            .label = "Love Your Enemies",
            .text = "But I say unto you, Love your enemies, bless them that curse you, do good to them that hate you, and pray for them which despitefully use you, and persecute you;",
        },
        .john15_13 => .{
            .reference = "John 15:13",
            .label = "Greater Love",
            .text = "Greater love hath no man than this, that a man lay down his life for his friends.",
        },
        .exodus14_14 => .{
            .reference = "Exodus 14:14",
            .label = "The LORD Shall Fight",
            .text = "The LORD shall fight for you, and ye shall hold your peace.",
        },
        .galatians5_1 => .{
            .reference = "Galatians 5:1",
            .label = "Stand Fast",
            .text = "Stand fast therefore in the liberty wherewith Christ hath made us free, and be not entangled again with the yoke of bondage.",
        },
        .joshua1_9 => .{
            .reference = "Joshua 1:9",
            .label = "Be Strong and of a Good Courage",
            .text = "Have not I commanded thee? Be strong and of a good courage; be not afraid, neither be thou dismayed: for the LORD thy God is with thee whithersoever thou goest.",
        },
        .corinthians13 => .{
            .reference = "1 Corinthians 13:4-7",
            .label = "Charity",
            .text = "Charity suffereth long, and is kind; charity envieth not; charity vaunteth not itself, is not puffed up, Doth not behave itself unseemly, seeketh not her own, is not easily provoked, thinketh no evil; Rejoiceth not in iniquity, but rejoiceth in the truth; Beareth all things, believeth all things, hopeth all things, endureth all things.",
        },
        .micah6_8 => .{
            .reference = "Micah 6:8",
            .label = "What the LORD Requires",
            .text = "He hath shewed thee, O man, what is good; and what doth the LORD require of thee, but to do justly, and to love mercy, and to walk humbly with thy God?",
        },
        .ruth1_16 => .{
            .reference = "Ruth 1:16",
            .label = "Whither Thou Goest",
            .text = "And Ruth said, Intreat me not to leave thee, or to return from following after thee: for whither thou goest, I will go; and where thou lodgest, I will lodge: thy people shall be my people, and thy God my God:",
        },
        .hebrews13_5 => .{
            .reference = "Hebrews 13:5",
            .label = "Never Forsaken",
            .text = "Let your conversation be without covetousness; and be content with such things as ye have: for he hath said, I will never leave thee, nor forsake thee.",
        },
        .psalm30_5 => .{
            .reference = "Psalm 30:5",
            .label = "Joy Cometh in the Morning",
            .text = "For his anger endureth but a moment; in his favour is life: weeping may endure for a night, but joy cometh in the morning.",
        },
        .isaiah40_31 => .{
            .reference = "Isaiah 40:31",
            .label = "Wings as Eagles",
            .text = "But they that wait upon the LORD shall renew their strength; they shall mount up with wings as eagles; they shall run, and not be weary; and they shall walk, and not faint.",
        },
        .kings19_12 => .{
            .reference = "1 Kings 19:12",
            .label = "A Still Small Voice",
            .text = "And after the earthquake a fire; but the LORD was not in the fire: and after the fire a still small voice.",
        },
        .psalm56_3 => .{
            .reference = "Psalm 56:3",
            .label = "What Time I Am Afraid",
            .text = "What time I am afraid, I will trust in thee.",
        },
        .psalm118_6 => .{
            .reference = "Psalm 118:6",
            .label = "The LORD Is on My Side",
            .text = "The LORD is on my side; I will not fear: what can man do unto me?",
        },
        .lamentations3_22 => .{
            .reference = "Lamentations 3:22-23",
            .label = "New Every Morning",
            .text = "It is of the LORD's mercies that we are not consumed, because his compassions fail not. They are new every morning: great is thy faithfulness.",
        },
        .ecclesiastes3_1 => .{
            .reference = "Ecclesiastes 3:1",
            .label = "A Time for Every Purpose",
            .text = "To every thing there is a season, and a time to every purpose under the heaven:",
        },
    };
}
