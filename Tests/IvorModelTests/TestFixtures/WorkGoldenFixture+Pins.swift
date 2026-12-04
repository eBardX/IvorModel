// © 2026 John Gary Pusey (see LICENSE.md)

// swiftlint:disable file_length

//
// The pinned encodings `WorkGoldenFixture.golden(for:)` returns, one per kind of content.
//
extension WorkGoldenFixture {

    // MARK: Internal Type Properties

    static let absoluteBeatGolden = #"""
        ((workID W$7hzX3VHRTRX07c831JGlRV)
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
         (realizations
          (((realizationID R$6PEy1JhqklHPM2j8IguU9A)
            (name Default)
            (defaults
             ((Flute
               ((patch ((generalMIDI1 ((program 74)))))))))
            (partTables
             ((P$6r7321HHgPXxrM8YFAm9Bf
               ((Oboe
                 ((patch ((generalMIDI1 ((program 69)))))
                  (channel 3))))))))))
         (content
          ((pitchNotation absolute)
           (timeBasis beat)
           (parts
            (((partID P$6r7321HHgPXxrM8YFAm9Bf)
              (name Golden)
              (strands
               (((strandID S$3Ul65wbHMP68heAOYmqLjm)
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
                 ((0 Flute)
                  (2
                   Oboe
                   ((entries (sample (sample instrument)))))))))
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
        ((workID W$6Gt4rMvtSzhzN3sidX1nYg)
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
         (realizations
          (((realizationID R$46XKHiPveoJtdYaS7wW9A9)
            (name Default)
            (defaults
             ((Flute
               ((patch ((generalMIDI1 ((program 74)))))))))
            (partTables
             ((P$4Em7wl5VDGmVNbGfQ0W8yy
               ((Oboe
                 ((patch ((generalMIDI1 ((program 69)))))
                  (channel 3))))))))))
         (content
          ((pitchNotation absolute)
           (timeBasis wall)
           (parts
            (((partID P$4Em7wl5VDGmVNbGfQ0W8yy)
              (name Golden)
              (strands
               (((strandID S$7IXnqu5q7mbHZQVcUHTrVd)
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
                 ((0 Flute)
                  (2000000
                   Oboe
                   ((entries (sample (sample instrument)))))))))
              (panMap
               ((entries ((1000000 (-45 0))))))
              (pedals
               ((sustain
                 ((entries
                   ((0 1/1) (3000000 0/1)))))))
              (markTable
               ((entries ((2000000 ((caesura #t)))))))
              (interpretationRules ((caesura 500000)))
              (extras
               ((entries (sample (sample part))))))))
           (keyTable
            ((entries
              ((0 ((fifths 2)))
               (2000000 ((fifths -1))))))))))
        """#

    static let keyboardBeatGolden = #"""
        ((workID W$1AfhNou9pEkGyvFbJCFBOU)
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
         (realizations
          (((realizationID R$2qSTBJ82BkFJac5yXlVOrn)
            (name Default)
            (defaults
             ((Flute
               ((patch ((generalMIDI1 ((program 74)))))))))
            (partTables
             ((P$1lrVoiMebJyNKHl9GXAjzr
               ((Oboe
                 ((patch ((generalMIDI1 ((program 69)))))
                  (channel 3))))))))))
         (content
          ((pitchNotation keyboard)
           (timeBasis beat)
           (parts
            (((partID P$1lrVoiMebJyNKHl9GXAjzr)
              (name Golden)
              (strands
               (((strandID S$075l8lzQLJbV7Ove1t1FDM)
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
                 ((0 Flute)
                  (2
                   Oboe
                   ((entries (sample (sample instrument)))))))))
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
        ((workID W$4si76b44ESX5OOpwWfjHqv)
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
         (realizations
          (((realizationID R$4Rdk4qBaeyn3wOIvLsWdRS)
            (name Default)
            (defaults
             ((Flute
               ((patch ((generalMIDI1 ((program 74)))))))))
            (partTables
             ((P$4ObL9k1izo1Z5utHmVv4R7
               ((Oboe
                 ((patch ((generalMIDI1 ((program 69)))))
                  (channel 3))))))))))
         (content
          ((pitchNotation keyboard)
           (timeBasis wall)
           (parts
            (((partID P$4ObL9k1izo1Z5utHmVv4R7)
              (name Golden)
              (strands
               (((strandID S$3laniuH7qGM7VvMboSGQvp)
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
                 ((0 Flute)
                  (2000000
                   Oboe
                   ((entries (sample (sample instrument)))))))))
              (panMap
               ((entries ((1000000 (-45 0))))))
              (pedals
               ((sustain
                 ((entries
                   ((0 1/1) (3000000 0/1)))))))
              (markTable
               ((entries ((2000000 ((caesura #t)))))))
              (interpretationRules ((caesura 500000)))
              (extras
               ((entries (sample (sample part))))))))
           (keyTable
            ((entries
              ((0 ((fifths 2)))
               (2000000 ((fifths -1))))))))))
        """#

    static let standardBeatGolden = #"""
        ((workID W$7ePGMztA2Edu5fl1rfzHwM)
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
         (realizations
          (((realizationID R$2yYctaMvmO2b5hlGfYB6SP)
            (name Default)
            (defaults
             ((Flute
               ((patch ((generalMIDI1 ((program 74)))))))))
            (partTables
             ((P$6XL2xvRx1cfnCJ3ObZXNV4
               ((Oboe
                 ((patch ((generalMIDI1 ((program 69)))))
                  (channel 3))))))))))
         (content
          ((pitchNotation standard)
           (timeBasis beat)
           (parts
            (((partID P$6XL2xvRx1cfnCJ3ObZXNV4)
              (name Golden)
              (strands
               (((strandID S$4QUkjFlN8Sb32SvpjNscHY)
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
                 ((0 Flute)
                  (2
                   Oboe
                   ((entries (sample (sample instrument)))))))))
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
        ((workID W$22FEDjAEeuvHEUVwRUISdq)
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
         (realizations
          (((realizationID R$7dCJcZFu0kAISAsQzzeVyy)
            (name Default)
            (defaults
             ((Flute
               ((patch ((generalMIDI1 ((program 74)))))))))
            (partTables
             ((P$7db7vmgd3uuNsney4WxA64
               ((Oboe
                 ((patch ((generalMIDI1 ((program 69)))))
                  (channel 3))))))))))
         (content
          ((pitchNotation standard)
           (timeBasis wall)
           (parts
            (((partID P$7db7vmgd3uuNsney4WxA64)
              (name Golden)
              (strands
               (((strandID S$7IRHnPgg9XJZ3yDyTjQa1C)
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
                 ((0 Flute)
                  (2000000
                   Oboe
                   ((entries (sample (sample instrument)))))))))
              (panMap
               ((entries ((1000000 (-45 0))))))
              (pedals
               ((sustain
                 ((entries
                   ((0 1/1) (3000000 0/1)))))))
              (markTable
               ((entries ((2000000 ((caesura #t)))))))
              (interpretationRules ((caesura 500000)))
              (extras
               ((entries (sample (sample part))))))))
           (keyTable
            ((entries
              ((0 ((fifths 2)))
               (2000000 ((fifths -1))))))))))
        """#
}

// swiftlint:enable file_length
