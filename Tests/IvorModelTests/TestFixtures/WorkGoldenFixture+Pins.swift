// © 2026 John Gary Pusey (see LICENSE.md)

// swiftlint:disable file_length

//
// The pinned encodings `WorkGoldenFixture.golden(for:)` returns, one per kind of content.
//
extension WorkGoldenFixture {

    // MARK: Internal Type Properties

    static let absoluteScoreGolden = #"""
        ((workID W$0AungXYpBgA6ZXGtteigwS)
         (version 1)
         (isLocked #f)
         (name Golden)
         (smpteStartTime ("25" "00:00:00:00"))
         (info
          ((subtitles ())
           (alternateTitles ())
           (credits ())
           (rights ())
           (remarks ())))
         (extras
          ((entries (sample (sample work)))))
         (strandGenerations ())
         (interpretationRules
          ((grace
            ((maximumShare 1/2)
             (perNote 40000)
             (slashedPlacement beforeBeat)
             (unslashedPlacement onBeat)))
           (trill
            ((extent ((span 3/4)))
             (partnerRule diatonic)
             (rate 12)
             (startNote partner)))
           (mordent ((extent ((count 2)))))
           (tremolo ((rate 16)))
           (arpeggio
            ((anchor lastOnBeat)
             (direction down)
             (spread ((perTone 50000)))))
           (fermata
            ((holds ((short ((stretch 3/2)))))
             (pauseAfter 500000)))
           (caesura 2000000)))
         (targetGrade professional)
         (instruments
          ((I$Flute00000000000000000
            ((name Flute)
             (shortName Fl.)
             (profile
              ((family woodwind)
               (soundID wind.flutes.flute)
               (defaultProgram ((program 74)))))))
           (I$Oboe000000000000000000
            ((name "Oboe d'Amore")
             (profile ((transposition "-m3")))))
           (I$Vanilla000000000000000 ((name Vanilla) (profile ())))))
         (defaultInstrumentID I$Vanilla000000000000000)
         (realizations
          (((realizationID R$5E8jBEpylpNFTJV0JiRqXq)
            (name Default)
            (defaults
             ((I$Flute00000000000000000
               ((patch ((generalMIDI1 ((program 74)))))))))
            (partTables
             ((P$58mCjNacWO1SQChwQRuIa6
               ((I$Oboe000000000000000000
                 ((patch ((generalMIDI1 ((program 69)))))
                  (channel 3))))))))))
         (content
          ((pitchNotation absolute)
           (timeBasis score)
           (parts
            (((partID P$58mCjNacWO1SQChwQRuIa6)
              (name Golden)
              (strands
               (((strandID S$3pWaI5yIvV2WN12tz31pGc)
                 (name "")
                 (noteTable
                  ((notes
                    ((0
                      1
                      220
                      220
                      ((entries (sample (sample note)))))
                     (1 1 330 440)
                     (2
                      1/2
                      440
                      440
                      ()
                      ((arpeggio
                        ((direction up) (group 1)))))))))
                 (balance 0))))
              (dynamicMap
               ((entries
                 ((0 2/5)
                  (2
                   7/10
                   ((entries (sample (sample dynamic)))))))))
              (instrumentTable
               ((entries
                 ((0 I$Flute00000000000000000)
                  (2
                   I$Oboe000000000000000000
                   ((entries (sample (sample instrument)))))
                  (3 ())))))
              (panMap
               ((entries ((1 (-45 0))))))
              (pedals
               ((sustain
                 ((entries
                   ((0 1/1) (3 0/1)))))))
              (markTable
               ((entries
                 ((2
                   ((fermata (((shape short)) 1/2))))))))
              (interpretationRules ((caesura 500000)))
              (targetGrade amateur)
              (extras
               ((entries (sample (sample part))))))))
           (tempoMap
            ((entries
              ((0 "1/4=120")
               (2
                "1/4=96"
                ((entries (sample (sample tempo)))))))
             (defaultTempo "1/4=60")))
           (meterTable
            ((entries
              ((0 "3/4") (3/4 "2+2+3/8")))
             (pickup 0)))
           (keyTable
            ((entries
              ((0 ((fifths 2)))
               (2 ((fifths -1))))))))))
        """#

    static let absoluteWallGolden = #"""
        ((workID W$1pKTvWx9CVkJJL4ZkcDF6N)
         (version 1)
         (isLocked #f)
         (name Golden)
         (smpteStartTime ("25" "00:00:00:00"))
         (info
          ((subtitles ())
           (alternateTitles ())
           (credits ())
           (rights ())
           (remarks ())))
         (extras
          ((entries (sample (sample work)))))
         (strandGenerations ())
         (interpretationRules
          ((grace
            ((maximumShare 1/2)
             (perNote 40000)
             (slashedPlacement beforeBeat)
             (unslashedPlacement onBeat)))
           (trill
            ((extent ((span 3/4)))
             (partnerRule diatonic)
             (rate 12)
             (startNote partner)))
           (mordent ((extent ((count 2)))))
           (tremolo ((rate 16)))
           (arpeggio
            ((anchor lastOnBeat)
             (direction down)
             (spread ((perTone 50000)))))
           (fermata
            ((holds ((short ((stretch 3/2)))))
             (pauseAfter 500000)))
           (caesura 2000000)))
         (targetGrade professional)
         (instruments
          ((I$Flute00000000000000000
            ((name Flute)
             (shortName Fl.)
             (profile
              ((family woodwind)
               (soundID wind.flutes.flute)
               (defaultProgram ((program 74)))))))
           (I$Oboe000000000000000000
            ((name "Oboe d'Amore")
             (profile ((transposition "-m3")))))
           (I$Vanilla000000000000000 ((name Vanilla) (profile ())))))
         (defaultInstrumentID I$Vanilla000000000000000)
         (realizations
          (((realizationID R$0OK5s71pAnHQDEYu5ZiyE5)
            (name Default)
            (defaults
             ((I$Flute00000000000000000
               ((patch ((generalMIDI1 ((program 74)))))))))
            (partTables
             ((P$0rL0PBctIwQ2KI5GSNQTx5
               ((I$Oboe000000000000000000
                 ((patch ((generalMIDI1 ((program 69)))))
                  (channel 3))))))))))
         (content
          ((pitchNotation absolute)
           (timeBasis wall)
           (parts
            (((partID P$0rL0PBctIwQ2KI5GSNQTx5)
              (name Golden)
              (strands
               (((strandID S$1AMP8cX3WBfZ1qWzVfBBYg)
                 (name "")
                 (noteTable
                  ((notes
                    ((0
                      1000000
                      220
                      220
                      ((entries (sample (sample note)))))
                     (1000000 1000000 330 440)
                     (2000000
                      500000
                      440
                      440
                      ()
                      ((arpeggio
                        ((direction up) (group 1)))))))))
                 (balance 0))))
              (dynamicMap
               ((entries
                 ((0 2/5)
                  (2000000
                   7/10
                   ((entries (sample (sample dynamic)))))))))
              (instrumentTable
               ((entries
                 ((0 I$Flute00000000000000000)
                  (2000000
                   I$Oboe000000000000000000
                   ((entries (sample (sample instrument)))))
                  (3000000 ())))))
              (panMap
               ((entries ((1000000 (-45 0))))))
              (pedals
               ((sustain
                 ((entries
                   ((0 1/1) (3000000 0/1)))))))
              (markTable
               ((entries ((2000000 ((caesura #t)))))))
              (interpretationRules ((caesura 500000)))
              (targetGrade amateur)
              (extras
               ((entries (sample (sample part))))))))
           (keyTable
            ((entries
              ((0 ((fifths 2)))
               (2000000 ((fifths -1))))))))))
        """#

    static let keyboardScoreGolden = #"""
        ((workID W$0ZB6LDQ1czz6uXi7EMJYGg)
         (version 1)
         (isLocked #f)
         (name Golden)
         (smpteStartTime ("25" "00:00:00:00"))
         (info
          ((subtitles ())
           (alternateTitles ())
           (credits ())
           (rights ())
           (remarks ())))
         (extras
          ((entries (sample (sample work)))))
         (strandGenerations ())
         (interpretationRules
          ((grace
            ((maximumShare 1/2)
             (perNote 40000)
             (slashedPlacement beforeBeat)
             (unslashedPlacement onBeat)))
           (trill
            ((extent ((span 3/4)))
             (partnerRule diatonic)
             (rate 12)
             (startNote partner)))
           (mordent ((extent ((count 2)))))
           (tremolo ((rate 16)))
           (arpeggio
            ((anchor lastOnBeat)
             (direction down)
             (spread ((perTone 50000)))))
           (fermata
            ((holds ((short ((stretch 3/2)))))
             (pauseAfter 500000)))
           (caesura 2000000)))
         (targetGrade professional)
         (instruments
          ((I$Flute00000000000000000
            ((name Flute)
             (shortName Fl.)
             (profile
              ((family woodwind)
               (soundID wind.flutes.flute)
               (defaultProgram ((program 74)))))))
           (I$Oboe000000000000000000
            ((name "Oboe d'Amore")
             (profile ((transposition "-m3")))))
           (I$Vanilla000000000000000 ((name Vanilla) (profile ())))))
         (defaultInstrumentID I$Vanilla000000000000000)
         (realizations
          (((realizationID R$74ffTlGQlCdnKXToR4gL2a)
            (name Default)
            (defaults
             ((I$Flute00000000000000000
               ((patch ((generalMIDI1 ((program 74)))))))))
            (partTables
             ((P$6phPzNHThto1ji0z3lvfbQ
               ((I$Oboe000000000000000000
                 ((patch ((generalMIDI1 ((program 69)))))
                  (channel 3))))))))))
         (content
          ((pitchNotation keyboard)
           (timeBasis score)
           (parts
            (((partID P$6phPzNHThto1ji0z3lvfbQ)
              (name Golden)
              (strands
               (((strandID S$2nnyKXDLG0cFesiWgl6rWB)
                 (name "")
                 (noteTable
                  ((notes
                    ((0
                      1
                      60
                      60
                      ((entries (sample (sample note)))))
                     (1 1 64 67)
                     (2
                      1/2
                      67
                      67
                      ()
                      ((arpeggio
                        ((direction up) (group 1)))))))))
                 (balance 0))))
              (dynamicMap
               ((entries
                 ((0 2/5)
                  (2
                   7/10
                   ((entries (sample (sample dynamic)))))))))
              (instrumentTable
               ((entries
                 ((0 I$Flute00000000000000000)
                  (2
                   I$Oboe000000000000000000
                   ((entries (sample (sample instrument)))))
                  (3 ())))))
              (panMap
               ((entries ((1 (-45 0))))))
              (pedals
               ((sustain
                 ((entries
                   ((0 1/1) (3 0/1)))))))
              (markTable
               ((entries
                 ((2
                   ((fermata (((shape long)) 1/4))))))))
              (interpretationRules ((caesura 500000)))
              (targetGrade amateur)
              (extras
               ((entries (sample (sample part))))))))
           (tempoMap
            ((entries
              ((0 "1/4=120")
               (2
                "1/4=96"
                ((entries (sample (sample tempo)))))))
             (defaultTempo "1/4=60")))
           (meterTable
            ((entries
              ((0 "3/4") (3/4 "2+2+3/8")))
             (pickup 0)))
           (keyTable
            ((entries
              ((0 ((fifths 2)))
               (2 ((fifths -1))))))))))
        """#

    static let keyboardWallGolden = #"""
        ((workID W$2D2FgcLdq7CCte8G00fMSB)
         (version 1)
         (isLocked #f)
         (name Golden)
         (smpteStartTime ("25" "00:00:00:00"))
         (info
          ((subtitles ())
           (alternateTitles ())
           (credits ())
           (rights ())
           (remarks ())))
         (extras
          ((entries (sample (sample work)))))
         (strandGenerations ())
         (interpretationRules
          ((grace
            ((maximumShare 1/2)
             (perNote 40000)
             (slashedPlacement beforeBeat)
             (unslashedPlacement onBeat)))
           (trill
            ((extent ((span 3/4)))
             (partnerRule diatonic)
             (rate 12)
             (startNote partner)))
           (mordent ((extent ((count 2)))))
           (tremolo ((rate 16)))
           (arpeggio
            ((anchor lastOnBeat)
             (direction down)
             (spread ((perTone 50000)))))
           (fermata
            ((holds ((short ((stretch 3/2)))))
             (pauseAfter 500000)))
           (caesura 2000000)))
         (targetGrade professional)
         (instruments
          ((I$Flute00000000000000000
            ((name Flute)
             (shortName Fl.)
             (profile
              ((family woodwind)
               (soundID wind.flutes.flute)
               (defaultProgram ((program 74)))))))
           (I$Oboe000000000000000000
            ((name "Oboe d'Amore")
             (profile ((transposition "-m3")))))
           (I$Vanilla000000000000000 ((name Vanilla) (profile ())))))
         (defaultInstrumentID I$Vanilla000000000000000)
         (realizations
          (((realizationID R$5s5doDANkTDZLzfrrhyP72)
            (name Default)
            (defaults
             ((I$Flute00000000000000000
               ((patch ((generalMIDI1 ((program 74)))))))))
            (partTables
             ((P$3ZyWmqUpq6P44K5Zy3ivV1
               ((I$Oboe000000000000000000
                 ((patch ((generalMIDI1 ((program 69)))))
                  (channel 3))))))))))
         (content
          ((pitchNotation keyboard)
           (timeBasis wall)
           (parts
            (((partID P$3ZyWmqUpq6P44K5Zy3ivV1)
              (name Golden)
              (strands
               (((strandID S$6izd8zD7W3LyuWWzAujobp)
                 (name "")
                 (noteTable
                  ((notes
                    ((0
                      1000000
                      60
                      60
                      ((entries (sample (sample note)))))
                     (1000000 1000000 64 67)
                     (2000000
                      500000
                      67
                      67
                      ()
                      ((arpeggio
                        ((direction up) (group 1)))))))))
                 (balance 0))))
              (dynamicMap
               ((entries
                 ((0 2/5)
                  (2000000
                   7/10
                   ((entries (sample (sample dynamic)))))))))
              (instrumentTable
               ((entries
                 ((0 I$Flute00000000000000000)
                  (2000000
                   I$Oboe000000000000000000
                   ((entries (sample (sample instrument)))))
                  (3000000 ())))))
              (panMap
               ((entries ((1000000 (-45 0))))))
              (pedals
               ((sustain
                 ((entries
                   ((0 1/1) (3000000 0/1)))))))
              (markTable
               ((entries ((2000000 ((caesura #t)))))))
              (interpretationRules ((caesura 500000)))
              (targetGrade amateur)
              (extras
               ((entries (sample (sample part))))))))
           (keyTable
            ((entries
              ((0 ((fifths 2)))
               (2000000 ((fifths -1))))))))))
        """#

    static let standardScoreGolden = #"""
        ((workID W$5bXPKopxIpxbz4AbJYegHZ)
         (version 1)
         (isLocked #f)
         (name Golden)
         (smpteStartTime ("25" "00:00:00:00"))
         (info
          ((subtitles ())
           (alternateTitles ())
           (credits ())
           (rights ())
           (remarks ())))
         (extras
          ((entries (sample (sample work)))))
         (strandGenerations ())
         (interpretationRules
          ((grace
            ((maximumShare 1/2)
             (perNote 40000)
             (slashedPlacement beforeBeat)
             (unslashedPlacement onBeat)))
           (trill
            ((extent ((span 3/4)))
             (partnerRule diatonic)
             (rate 12)
             (startNote partner)))
           (mordent ((extent ((count 2)))))
           (tremolo ((rate 16)))
           (arpeggio
            ((anchor lastOnBeat)
             (direction down)
             (spread ((perTone 50000)))))
           (fermata
            ((holds ((short ((stretch 3/2)))))
             (pauseAfter 500000)))
           (caesura 2000000)))
         (targetGrade professional)
         (instruments
          ((I$Flute00000000000000000
            ((name Flute)
             (shortName Fl.)
             (profile
              ((family woodwind)
               (soundID wind.flutes.flute)
               (defaultProgram ((program 74)))))))
           (I$Oboe000000000000000000
            ((name "Oboe d'Amore")
             (profile ((transposition "-m3")))))
           (I$Vanilla000000000000000 ((name Vanilla) (profile ())))))
         (defaultInstrumentID I$Vanilla000000000000000)
         (realizations
          (((realizationID R$1XX2C9yTY03UZb3TZbMKtF)
            (name Default)
            (defaults
             ((I$Flute00000000000000000
               ((patch ((generalMIDI1 ((program 74)))))))))
            (partTables
             ((P$0k19xGDIURa9uBWiEpbcUL
               ((I$Oboe000000000000000000
                 ((patch ((generalMIDI1 ((program 69)))))
                  (channel 3))))))))))
         (content
          ((pitchNotation standard)
           (timeBasis score)
           (parts
            (((partID P$0k19xGDIURa9uBWiEpbcUL)
              (name Golden)
              (strands
               (((strandID S$06L72n5kYFDxpp53Cz8YTW)
                 (name "")
                 (noteTable
                  ((notes
                    ((0
                      1
                      "C♮4"
                      "C♮4"
                      ((entries (sample (sample note)))))
                     (1 1 "E♮4" "G♮4")
                     (2
                      1/2
                      "G♮4"
                      "G♮4"
                      ()
                      ((arpeggio
                        ((direction up) (group 1)))))
                     (4
                      1
                      "C♮5"
                      "C♮5"
                      ()
                      ((arpeggio
                        ((execution ((spread ((perTone 1/64)))))
                         (group 1)))
                       (fermata
                        ((execution ((hold ((added 1/4)))))
                         (shape long)))
                       (graceAfter
                        ((events ((("B♮4")) (("C♮5"))))
                         (execution ((fromMain ((share 1/4)))))))
                       (graceBefore ((events ((("D♮5") 1/16)))))
                       (ornament
                        ((sign ((trill #t)))
                         (partner ((step ((side above)))))
                         (execution ((rate ((noteValue 1/32)))))))))))))
                 (balance 0))))
              (dynamicMap
               ((entries
                 ((0 2/5)
                  (2
                   7/10
                   ((entries (sample (sample dynamic)))))))))
              (instrumentTable
               ((entries
                 ((0 I$Flute00000000000000000)
                  (2
                   I$Oboe000000000000000000
                   ((entries (sample (sample instrument)))))
                  (3 ())))))
              (panMap
               ((entries ((1 (-45 0))))))
              (pedals
               ((sustain
                 ((entries
                   ((0 1/1) (3 0/1)))))))
              (markTable
               ((entries
                 ((2
                   ((fermata (((shape short)) 1/2))))))))
              (interpretationRules ((caesura 500000)))
              (targetGrade amateur)
              (extras
               ((entries (sample (sample part))))))))
           (tempoMap
            ((entries
              ((0 "1/4=120")
               (2
                "1/4=96"
                ((entries (sample (sample tempo)))))))
             (defaultTempo "1/4=60")))
           (meterTable
            ((entries
              ((0 "3/4") (3/4 "2+2+3/8")))
             (pickup 0)))
           (keyTable
            ((entries
              ((0 ((fifths 2)))
               (2 ((fifths -1))))))))))
        """#

    static let standardWallGolden = #"""
        ((workID W$0TMtlOoFc9EDiAzjJ3U8VD)
         (version 1)
         (isLocked #f)
         (name Golden)
         (smpteStartTime ("25" "00:00:00:00"))
         (info
          ((subtitles ())
           (alternateTitles ())
           (credits ())
           (rights ())
           (remarks ())))
         (extras
          ((entries (sample (sample work)))))
         (strandGenerations ())
         (interpretationRules
          ((grace
            ((maximumShare 1/2)
             (perNote 40000)
             (slashedPlacement beforeBeat)
             (unslashedPlacement onBeat)))
           (trill
            ((extent ((span 3/4)))
             (partnerRule diatonic)
             (rate 12)
             (startNote partner)))
           (mordent ((extent ((count 2)))))
           (tremolo ((rate 16)))
           (arpeggio
            ((anchor lastOnBeat)
             (direction down)
             (spread ((perTone 50000)))))
           (fermata
            ((holds ((short ((stretch 3/2)))))
             (pauseAfter 500000)))
           (caesura 2000000)))
         (targetGrade professional)
         (instruments
          ((I$Flute00000000000000000
            ((name Flute)
             (shortName Fl.)
             (profile
              ((family woodwind)
               (soundID wind.flutes.flute)
               (defaultProgram ((program 74)))))))
           (I$Oboe000000000000000000
            ((name "Oboe d'Amore")
             (profile ((transposition "-m3")))))
           (I$Vanilla000000000000000 ((name Vanilla) (profile ())))))
         (defaultInstrumentID I$Vanilla000000000000000)
         (realizations
          (((realizationID R$1iY2vcVtmR0KgVb48uLyVs)
            (name Default)
            (defaults
             ((I$Flute00000000000000000
               ((patch ((generalMIDI1 ((program 74)))))))))
            (partTables
             ((P$4R4D7SyzairQNzYInqQA1U
               ((I$Oboe000000000000000000
                 ((patch ((generalMIDI1 ((program 69)))))
                  (channel 3))))))))))
         (content
          ((pitchNotation standard)
           (timeBasis wall)
           (parts
            (((partID P$4R4D7SyzairQNzYInqQA1U)
              (name Golden)
              (strands
               (((strandID S$2uqWe3WWNSkxs6ZFrxFbvM)
                 (name "")
                 (noteTable
                  ((notes
                    ((0
                      1000000
                      "C♮4"
                      "C♮4"
                      ((entries (sample (sample note)))))
                     (1000000 1000000 "E♮4" "G♮4")
                     (2000000
                      500000
                      "G♮4"
                      "G♮4"
                      ()
                      ((arpeggio
                        ((direction up) (group 1)))))))))
                 (balance 0))))
              (dynamicMap
               ((entries
                 ((0 2/5)
                  (2000000
                   7/10
                   ((entries (sample (sample dynamic)))))))))
              (instrumentTable
               ((entries
                 ((0 I$Flute00000000000000000)
                  (2000000
                   I$Oboe000000000000000000
                   ((entries (sample (sample instrument)))))
                  (3000000 ())))))
              (panMap
               ((entries ((1000000 (-45 0))))))
              (pedals
               ((sustain
                 ((entries
                   ((0 1/1) (3000000 0/1)))))))
              (markTable
               ((entries ((2000000 ((caesura #t)))))))
              (interpretationRules ((caesura 500000)))
              (targetGrade amateur)
              (extras
               ((entries (sample (sample part))))))))
           (keyTable
            ((entries
              ((0 ((fifths 2)))
               (2000000 ((fifths -1))))))))))
        """#
}

// swiftlint:enable file_length
