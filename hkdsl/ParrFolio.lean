-- Parr-Folio Algebra (PF): a number-free proof-debt calculus.
--
-- Source: Ahmad's PF calculus message (2026-11-30). The message claims five
-- hundred lemmas; its text contains four hundred seventy distinct lemma
-- statements (Block B lists sixty-five, not one hundred). This file records
-- exactly the statements present in the message, under their given names
-- (four name typos normalised: "abee" -> "abeae", "aeeae" -> "aaeae",
-- "aceae_a" -> "aceaa", "acbcb" -> "aebcb", "addeaa" -> "addea",
-- "adeded" -> "adedd"). The thirty missing Block B statements are NOT
-- invented here; they remain unrecorded until Ahmad supplies them.
--
-- STATUS: OPEN PROOF DEBT. Every ParrFabricationDebt_* below is a `def`
-- (a Prop statement), NOT a proved theorem. None of them is discharged.
-- A lemma is discharged only by a kernel-checked proof establishing
-- CleanPaper for the corresponding folio derivation. An `axiom` here
-- introduces the PF vocabulary only; it proves nothing.
--
-- Disambiguation (forced by the message, which uses one name for both a
-- relation and an operation): QuillStep / QuillWeld / FibreJoin / SealStep
-- name relations (List PF -> Prop) in hypothesis position, and the
-- lowercase quillStep / quillWeld / fibreJoin / sealStep name the
-- PF-valued operations inside Debt (...) and CleanPaper (...).
-- All PF entities (folios, propositions-as-objects, seals, derivations,
-- debt values) share the single opaque type PF; every named predicate
-- takes a list of PF arguments, so a predicate used with one argument
-- (PaperGrounded [φ]) and with two (PaperGrounded [f, φ]) is one
-- predicate, not two.

namespace ParrFolio

axiom PF : Type
axiom Debt : PF → PF
axiom EmptyDebt : PF
axiom quillStep : PF → PF → PF
axiom quillWeld : PF → PF → PF
axiom fibreJoin : PF → PF → PF
axiom sealStep : PF → PF → PF

axiom AbsentWitness : List PF → Prop
axiom AbstractOverclaim : List PF → Prop
axiom AmbiguousReference : List PF → Prop
axiom AmbiguousStamp : List PF → Prop
axiom AmbiguousSymbol : List PF → Prop
axiom AnachronisticFolio : List PF → Prop
axiom ArityClash : List PF → Prop
axiom AssertedAsTheorem : List PF → Prop
axiom Asserts : List PF → Prop
axiom AssumedLemma : List PF → Prop
axiom AttestedWithoutProof : List PF → Prop
axiom BackdatedClaim : List PF → Prop
axiom BlankFolioAssertion : List PF → Prop
axiom BlankGloss : List PF → Prop
axiom BlankMap : List PF → Prop
axiom BlankStep : List PF → Prop
axiom BlankTheorem : List PF → Prop
axiom BleachedFolio : List PF → Prop
axiom BlindLedger : List PF → Prop
axiom BluffedSeal : List PF → Prop
axiom BlurredFolio : List PF → Prop
axiom BlurredQuill : List PF → Prop
axiom BorrowedClaim : List PF → Prop
axiom BrokenAdjunction : List PF → Prop
axiom BrokenAuditTrail : List PF → Prop
axiom BrokenFolioLink : List PF → Prop
axiom BrokenGloss : List PF → Prop
axiom BrokenReference : List PF → Prop
axiom BrokenSeam : List PF → Prop
axiom BrokenWax : List PF → Prop
axiom CategoryError : List PF → Prop
axiom CircularDefinition : List PF → Prop
axiom CircularFolioChain : List PF → Prop
axiom CircularGloss : List PF → Prop
axiom CircularReference : List PF → Prop
axiom CircularStep : List PF → Prop
axiom ClaimedClosedWithoutKernel : List PF → Prop
axiom ClaimedTotality : List PF → Prop
axiom Clash : List PF → Prop
axiom CleanPaper : List PF → Prop
axiom ClippedDerivation : List PF → Prop
axiom ClippedFolio : List PF → Prop
axiom ClosedProof : List PF → Prop
axiom CollidingLabel : List PF → Prop
axiom ConclusionBluff : List PF → Prop
axiom ContradictoryFolio : List PF → Prop
axiom ContradictoryStep : List PF → Prop
axiom CosmeticClosure : List PF → Prop
axiom CosmeticSeal : List PF → Prop
axiom CrossDomainLeap : List PF → Prop
axiom DanglingRelation : List PF → Prop
axiom DeletedHypothesis : List PF → Prop
axiom DetachedCorollary : List PF → Prop
axiom DetachedFolio : List PF → Prop
axiom DetachedGloss : List PF → Prop
axiom DetachedMap : List PF → Prop
axiom DetachedReceipt : List PF → Prop
axiom DetachedReference : List PF → Prop
axiom DetachedSeal : List PF → Prop
axiom DetachedStep : List PF → Prop
axiom DetachedTheorem : List PF → Prop
axiom DisconnectedNote : List PF → Prop
axiom DisjointMargin : List PF → Prop
axiom DisplacedClaim : List PF → Prop
axiom DisplacedFolio : List PF → Prop
axiom DisputedFolio : List PF → Prop
axiom DisputedLedger : List PF → Prop
axiom DistortedProvenance : List PF → Prop
axiom DistortedQuote : List PF → Prop
axiom DriftFolio : List PF → Prop
axiom DriftFolioJoin : List PF → Prop
axiom DriftFunctor : List PF → Prop
axiom DriftGloss : List PF → Prop
axiom ErasedPremise : List PF → Prop
axiom ErroneousFolio : List PF → Prop
axiom ErroneousLedger : List PF → Prop
axiom ExaggeratedScope : List PF → Prop
axiom ExtraneousGloss : List PF → Prop
axiom Fabricated : List PF → Prop
axiom FabricatedAttribution : List PF → Prop
axiom FabricatedBridge : List PF → Prop
axiom FabricatedCitation : List PF → Prop
axiom FabricatedCompleteness : List PF → Prop
axiom FabricatedDefinition : List PF → Prop
axiom FabricatedDerivation : List PF → Prop
axiom FabricatedFolio : List PF → Prop
axiom FabricatedInference : List PF → Prop
axiom FabricatedLedger : List PF → Prop
axiom FabricatedNote : List PF → Prop
axiom FabricatedOrder : List PF → Prop
axiom FabricatedOrigin : List PF → Prop
axiom FabricatedSource : List PF → Prop
axiom FabricatedSourceRef : List PF → Prop
axiom FabricatedTheorem : List PF → Prop
axiom FabricatedTotality : List PF → Prop
axiom FadedFolio : List PF → Prop
axiom FadedInscription : List PF → Prop
axiom FalseAttestation : List PF → Prop
axiom FalseClosure : List PF → Prop
axiom FalseEquivalence : List PF → Prop
axiom FalseProvenance : List PF → Prop
axiom FalseSeam : List PF → Prop
axiom FibreJoin : List PF → Prop
axiom FictiveEmbedding : List PF → Prop
axiom FictiveFolio : List PF → Prop
axiom FictiveGloss : List PF → Prop
axiom FictiveInference : List PF → Prop
axiom FictiveLedger : List PF → Prop
axiom FictiveProofStep : List PF → Prop
axiom FictiveReference : List PF → Prop
axiom FictiveSoundness : List PF → Prop
axiom FictiveStep : List PF → Prop
axiom FictiveTheorem : List PF → Prop
axiom FlippedConverse : List PF → Prop
axiom FloatingScholium : List PF → Prop
axiom ForcedFolioJoin : List PF → Prop
axiom ForgedCitation : List PF → Prop
axiom ForgedReceipt : List PF → Prop
axiom ForgedSeal : List PF → Prop
axiom ForkedLedger : List PF → Prop
axiom FracturedChain : List PF → Prop
axiom GapInLedger : List PF → Prop
axiom GenuineProof : List PF → Prop
axiom GhostAuthor : List PF → Prop
axiom GhostQuill : List PF → Prop
axiom GhostTrace : List PF → Prop
axiom HandWavedStep : List PF → Prop
axiom HasAntecedentFolio : List PF → Prop
axiom HasDebt : List PF → Prop
axiom HasFabrication : List PF → Prop
axiom HasFibreDebt : List PF → Prop
axiom HasPalimpsestDebt : List PF → Prop
axiom HasTwistDrift : List PF → Prop
axiom HasVacuousSeal : List PF → Prop
axiom HasWeldClash : List PF → Prop
axiom HiddenErasure : List PF → Prop
axiom HollowAttribution : List PF → Prop
axiom HollowDefinition : List PF → Prop
axiom HollowFolio : List PF → Prop
axiom HollowInference : List PF → Prop
axiom HollowInferenceRule : List PF → Prop
axiom HollowNote : List PF → Prop
axiom HollowReceipt : List PF → Prop
axiom HollowReference : List PF → Prop
axiom HollowSeal : List PF → Prop
axiom HollowSoundness : List PF → Prop
axiom HollowSourceRef : List PF → Prop
axiom HollowStep : List PF → Prop
axiom HollowTheorem : List PF → Prop
axiom HollowTranslation : List PF → Prop
axiom HollowWeld : List PF → Prop
axiom HoppedPremise : List PF → Prop
axiom IllTypedClaim : List PF → Prop
axiom IllegibleBridge : List PF → Prop
axiom ImpureDefinition : List PF → Prop
axiom InflatedClaim : List PF → Prop
axiom InformalLeap : List PF → Prop
axiom IntroductionInflation : List PF → Prop
axiom InventedScholium : List PF → Prop
axiom InvertedAttribution : List PF → Prop
axiom InvertedSequence : List PF → Prop
axiom JumpedStep : List PF → Prop
axiom LeapedProof : List PF → Prop
axiom LooseFolio : List PF → Prop
axiom LooseFolioSeam : List PF → Prop
axiom LooseGloss : List PF → Prop
axiom LooseProjection : List PF → Prop
axiom MarginaliaFibre : List PF → Prop
axiom MaskedCorrection : List PF → Prop
axiom MisattributedClaim : List PF → Prop
axiom MismatchedCarrier : List PF → Prop
axiom MisquotedClaim : List PF → Prop
axiom MissingCitation : List PF → Prop
axiom MissingFunctor : List PF → Prop
axiom MissingProofBody : List PF → Prop
axiom MissingQuantifierBound : List PF → Prop
axiom MissingReceipt : List PF → Prop
axiom OmittedStep : List PF → Prop
axiom OpaqueDefinition : List PF → Prop
axiom OrphanFolio : List PF → Prop
axiom OrphanGloss : List PF → Prop
axiom OrphanMap : List PF → Prop
axiom OrphanReference : List PF → Prop
axiom OrphanStep : List PF → Prop
axiom OrphanTheorem : List PF → Prop
axiom OutOfContextClaim : List PF → Prop
axiom OutOfOrderFolio : List PF → Prop
axiom OverclaimedSeal : List PF → Prop
axiom OverclaimedTheorem : List PF → Prop
axiom OverloadedTerm : List PF → Prop
axiom OverwrittenFolio : List PF → Prop
axiom PalimpsestErasure : List PF → Prop
axiom PaperGrounded : List PF → Prop
axiom PaperlessSeal : List PF → Prop
axiom ParchmentTwist : List PF → Prop
axiom PhantomFolio : List PF → Prop
axiom PhantomGloss : List PF → Prop
axiom PhantomInference : List PF → Prop
axiom PhantomLemma : List PF → Prop
axiom PhantomMap : List PF → Prop
axiom PhantomOrigin : List PF → Prop
axiom PhantomReceipt : List PF → Prop
axiom PhantomReference : List PF → Prop
axiom PhantomSeal : List PF → Prop
axiom PhantomSoundness : List PF → Prop
axiom PhantomStep : List PF → Prop
axiom PhantomTheorem : List PF → Prop
axiom PhantomWeld : List PF → Prop
axiom PlaceholderProof : List PF → Prop
axiom PrematureClosure : List PF → Prop
axiom PrematureConclusion : List PF → Prop
axiom PrematureFolio : List PF → Prop
axiom PrematureMap : List PF → Prop
axiom PrematureReference : List PF → Prop
axiom PrematureSeal : List PF → Prop
axiom PrematureStep : List PF → Prop
axiom PrematureTheorem : List PF → Prop
axiom PrematureWeld : List PF → Prop
axiom PremiseGap : List PF → Prop
axiom QuillStep : List PF → Prop
axiom QuillWeld : List PF → Prop
axiom RedactedLemma : List PF → Prop
axiom RetroactiveFolio : List PF → Prop
axiom ReusedSeal : List PF → Prop
axiom ReversedFolio : List PF → Prop
axiom RupturedFolio : List PF → Prop
axiom ScorchedMargin : List PF → Prop
axiom ScrambledOrder : List PF → Prop
axiom ScrapedInk : List PF → Prop
axiom SealStep : List PF → Prop
axiom SeveredChain : List PF → Prop
axiom SeveredMargin : List PF → Prop
axiom SeveredProvenance : List PF → Prop
axiom ShadowedSymbol : List PF → Prop
axiom ShiftOfMeaning : List PF → Prop
axiom ShiftedFolio : List PF → Prop
axiom SilentRevision : List PF → Prop
axiom SkewedAttribution : List PF → Prop
axiom SkewedFolio : List PF → Prop
axiom SkewedFolioWeld : List PF → Prop
axiom SkewedGloss : List PF → Prop
axiom SkewedMap : List PF → Prop
axiom SkippedLemma : List PF → Prop
axiom SkippedStep : List PF → Prop
axiom SmudgedProof : List PF → Prop
axiom SortMismatch : List PF → Prop
axiom SpeciousConverse : List PF → Prop
axiom SpeciousDefinition : List PF → Prop
axiom SpeciousFolio : List PF → Prop
axiom SpeciousInference : List PF → Prop
axiom SpeciousLedger : List PF → Prop
axiom SpeciousLemma : List PF → Prop
axiom SpeciousOrder : List PF → Prop
axiom SpeciousSoundness : List PF → Prop
axiom SpeciousSourceRef : List PF → Prop
axiom SpeciousStep : List PF → Prop
axiom SpeculativeFolio : List PF → Prop
axiom SpoofedOrigin : List PF → Prop
axiom SpuriousGloss : List PF → Prop
axiom SpuriousLift : List PF → Prop
axiom SpuriousNote : List PF → Prop
axiom SpuriousReference : List PF → Prop
axiom SpuriousStep : List PF → Prop
axiom SpuriousTheorem : List PF → Prop
axiom StaleFolio : List PF → Prop
axiom StaleReceipt : List PF → Prop
axiom StaleReference : List PF → Prop
axiom StaleSeal : List PF → Prop
axiom StaleStep : List PF → Prop
axiom StrippedJustification : List PF → Prop
axiom StubTheorem : List PF → Prop
axiom SummaryDrift : List PF → Prop
axiom SuppressedCounterexample : List PF → Prop
axiom SwappedAuthorship : List PF → Prop
axiom SyntheticJoin : List PF → Prop
axiom TautologicalClaim : List PF → Prop
axiom TornFolio : List PF → Prop
axiom TransposedFolio : List PF → Prop
axiom TrivialAssertion : List PF → Prop
axiom TruncatedFolio : List PF → Prop
axiom TruncatedLedger : List PF → Prop
axiom TruncatedProof : List PF → Prop
axiom TwistedPremise : List PF → Prop
axiom UnalignedQuill : List PF → Prop
axiom UnanchoredGloss : List PF → Prop
axiom UnanchoredLedger : List PF → Prop
axiom UnanchoredLink : List PF → Prop
axiom UnanchoredNotation : List PF → Prop
axiom UnanchoredSeal : List PF → Prop
axiom UnattestedRemainder : List PF → Prop
axiom UnbackedClaim : List PF → Prop
axiom UnbackedReference : List PF → Prop
axiom UnbackedStep : List PF → Prop
axiom UnbackedSummary : List PF → Prop
axiom UnbackedTheorem : List PF → Prop
axiom UnboundVariable : List PF → Prop
axiom UncheckedComposition : List PF → Prop
axiom UncheckedDefinition : List PF → Prop
axiom UncheckedFolio : List PF → Prop
axiom UncheckedHypothesis : List PF → Prop
axiom UncheckedInference : List PF → Prop
axiom UncheckedLedger : List PF → Prop
axiom UncheckedMorphism : List PF → Prop
axiom UncheckedNote : List PF → Prop
axiom UncheckedReference : List PF → Prop
axiom UncheckedSoundness : List PF → Prop
axiom UncheckedSource : List PF → Prop
axiom UncheckedStamp : List PF → Prop
axiom UncheckedStep : List PF → Prop
axiom UncheckedTrail : List PF → Prop
axiom UncheckedTwist : List PF → Prop
axiom UnclosedBridge : List PF → Prop
axiom UnclosedDefinition : List PF → Prop
axiom UnclosedFolio : List PF → Prop
axiom UnclosedGloss : List PF → Prop
axiom UnclosedInference : List PF → Prop
axiom UnclosedLedger : List PF → Prop
axiom UnclosedOrder : List PF → Prop
axiom UnclosedReference : List PF → Prop
axiom UnclosedSeal : List PF → Prop
axiom UnclosedTheorem : List PF → Prop
axiom UnclosedTotality : List PF → Prop
axiom UnclosedTwist : List PF → Prop
axiom UnclosedWeld : List PF → Prop
axiom UndefinedPredicate : List PF → Prop
axiom UnexaminedSeal : List PF → Prop
axiom UnformalizedDefinition : List PF → Prop
axiom UngroundedBridge : List PF → Prop
axiom UngroundedConclusion : List PF → Prop
axiom UngroundedConjecture : List PF → Prop
axiom UngroundedFolio : List PF → Prop
axiom UngroundedLowering : List PF → Prop
axiom UngroundedNote : List PF → Prop
axiom UngroundedOrder : List PF → Prop
axiom UngroundedReference : List PF → Prop
axiom UngroundedStamp : List PF → Prop
axiom UngroundedStep : List PF → Prop
axiom UngroundedTwist : List PF → Prop
axiom UnhealedPalimpsest : List PF → Prop
axiom UninscribedPremise : List PF → Prop
axiom UnjustifiedAnalogy : List PF → Prop
axiom UnlinkedAxiom : List PF → Prop
axiom UnorderedPremise : List PF → Prop
axiom UnpaidFabrication : List PF → Prop
axiom UnprovedBridge : List PF → Prop
axiom UnprovedCompleteness : List PF → Prop
axiom UnprovedConjecture : List PF → Prop
axiom UnprovedConverse : List PF → Prop
axiom UnprovedFolio : List PF → Prop
axiom UnprovedGeneralization : List PF → Prop
axiom UnprovedGloss : List PF → Prop
axiom UnprovedIsomorphism : List PF → Prop
axiom UnprovedLedger : List PF → Prop
axiom UnprovedMap : List PF → Prop
axiom UnprovedOrigin : List PF → Prop
axiom UnprovedSoundness : List PF → Prop
axiom UnprovedTotality : List PF → Prop
axiom UnprovenInference : List PF → Prop
axiom UnprovenOrder : List PF → Prop
axiom UnprovenReduction : List PF → Prop
axiom UnprovenSeal : List PF → Prop
axiom UnprovenStep : List PF → Prop
axiom UnreconciledLedger : List PF → Prop
axiom UnrecordedEdit : List PF → Prop
axiom UnrepairedPalimpsest : List PF → Prop
axiom UnresolvedName : List PF → Prop
axiom UnsealedLedger : List PF → Prop
axiom UnsealedProof : List PF → Prop
axiom UnsettledGlue : List PF → Prop
axiom UnstatedCarrier : List PF → Prop
axiom UnstatedCodomain : List PF → Prop
axiom UnstatedDomain : List PF → Prop
axiom UnverifiedAuthorship : List PF → Prop
axiom UnverifiedClaim : List PF → Prop
axiom UnverifiedFolio : List PF → Prop
axiom UnverifiedGloss : List PF → Prop
axiom UnverifiedGlue : List PF → Prop
axiom UnverifiedMap : List PF → Prop
axiom UnverifiedReceipt : List PF → Prop
axiom UnverifiedReference : List PF → Prop
axiom UnverifiedStamp : List PF → Prop
axiom UnverifiedTwist : List PF → Prop
axiom UnwarrantedGenerality : List PF → Prop
axiom VacuousSeal : List PF → Prop
axiom VacuousStatement : List PF → Prop
axiom ValidDerivation : List PF → Prop
axiom VoidAttestation : List PF → Prop
axiom VoidBridge : List PF → Prop
axiom VoidFolio : List PF → Prop
axiom VoidGloss : List PF → Prop
axiom VoidLedger : List PF → Prop
axiom VoidReference : List PF → Prop

def ParrFabricationDebt_aaaaa : Prop := ∀ f φ : PF, Fabricated [f, φ] → Debt (quillStep f φ) ≠ EmptyDebt
def ParrFabricationDebt_aaaab : Prop := ∀ f φ : PF, ¬ HasAntecedentFolio [f, φ] → UnpaidFabrication [f, φ]
def ParrFabricationDebt_aaaac : Prop := ∀ f φ : PF, GhostQuill [f, φ] → ¬ PaperGrounded [f, φ]
def ParrFabricationDebt_aaaad : Prop := ∀ f φ : PF, ForgedCitation [f, φ] → Debt (quillStep f φ) ≠ EmptyDebt
def ParrFabricationDebt_aaaae : Prop := ∀ f φ : PF, CircularFolioChain [f, φ] → ¬ ValidDerivation [f, φ]
def ParrFabricationDebt_aaaba : Prop := ∀ f φ : PF, OrphanTheorem [f, φ] → Debt (quillStep f φ) ≠ EmptyDebt
def ParrFabricationDebt_aaabb : Prop := ∀ f φ : PF, UninscribedPremise [f, φ] → ¬ ClosedProof [f, φ]
def ParrFabricationDebt_aaabc : Prop := ∀ f φ : PF, PhantomLemma [f, φ] → UnpaidFabrication [f, φ]
def ParrFabricationDebt_aaabd : Prop := ∀ f φ : PF, DetachedCorollary [f, φ] → Debt (quillStep f φ) ≠ EmptyDebt
def ParrFabricationDebt_aaabe : Prop := ∀ f φ : PF, InventedScholium [f, φ] → ¬ PaperGrounded [f, φ]
def ParrFabricationDebt_aaaca : Prop := ∀ f φ : PF, SpuriousGloss [f, φ] → Debt (quillStep f φ) ≠ EmptyDebt
def ParrFabricationDebt_aaacb : Prop := ∀ f φ : PF, BlankFolioAssertion [f, φ] → ¬ ValidDerivation [f, φ]
def ParrFabricationDebt_aaacc : Prop := ∀ f φ : PF, FabricatedSource [f, φ] → UnpaidFabrication [f, φ]
def ParrFabricationDebt_aaacd : Prop := ∀ f φ : PF, SeveredChain [f, φ] → Debt (quillStep f φ) ≠ EmptyDebt
def ParrFabricationDebt_aaace : Prop := ∀ f φ : PF, UnlinkedAxiom [f, φ] → ¬ ClosedProof [f, φ]
def ParrFabricationDebt_aaada : Prop := ∀ f φ : PF, FictiveProofStep [f, φ] → Debt (quillStep f φ) ≠ EmptyDebt
def ParrFabricationDebt_aaadb : Prop := ∀ f φ : PF, HollowInference [f, φ] → ¬ PaperGrounded [f, φ]
def ParrFabricationDebt_aaadc : Prop := ∀ f φ : PF, AbsentWitness [f, φ] → UnpaidFabrication [f, φ]
def ParrFabricationDebt_aaadd : Prop := ∀ f φ : PF, BrokenFolioLink [f, φ] → Debt (quillStep f φ) ≠ EmptyDebt
def ParrFabricationDebt_aaade : Prop := ∀ f φ : PF, UnbackedClaim [f, φ] → ¬ ValidDerivation [f, φ]
def ParrFabricationDebt_aaaea : Prop := ∀ f φ : PF, FabricatedAttribution [f, φ] → Debt (quillStep f φ) ≠ EmptyDebt
def ParrFabricationDebt_aaaeb : Prop := ∀ f φ : PF, MissingProofBody [f, φ] → ¬ ClosedProof [f, φ]
def ParrFabricationDebt_aaaec : Prop := ∀ f φ : PF, SpeculativeFolio [f, φ] → UnpaidFabrication [f, φ]
def ParrFabricationDebt_aaaed : Prop := ∀ f φ : PF, UngroundedConclusion [f, φ] → Debt (quillStep f φ) ≠ EmptyDebt
def ParrFabricationDebt_aaaee : Prop := ∀ f φ : PF, FabricatedDerivation [f, φ] → ¬ PaperGrounded [f, φ]
def ParrFabricationDebt_aabaa : Prop := ∀ f g φ : PF, PalimpsestErasure [f, g] → GhostTrace [f, g, φ] → Debt (quillStep f φ) ≠ EmptyDebt
def ParrFabricationDebt_aabab : Prop := ∀ f g φ : PF, ScrapedInk [f, g] → ¬ CleanPaper [f]
def ParrFabricationDebt_aabac : Prop := ∀ f g φ : PF, OverwrittenFolio [f, g] → UnattestedRemainder [f, g]
def ParrFabricationDebt_aabad : Prop := ∀ f g φ : PF, ErasedPremise [f, g] → Debt (quillStep f φ) ≠ EmptyDebt
def ParrFabricationDebt_aabae : Prop := ∀ f g φ : PF, UnrepairedPalimpsest [f, g] → ¬ ValidDerivation [f, φ]
def ParrFabricationDebt_aabba : Prop := ∀ f g φ : PF, HiddenErasure [f, g] → Debt (quillStep f φ) ≠ EmptyDebt
def ParrFabricationDebt_aabbb : Prop := ∀ f g φ : PF, MaskedCorrection [f, g] → ¬ PaperGrounded [f, φ]
def ParrFabricationDebt_aabbc : Prop := ∀ f g φ : PF, StrippedJustification [f, g] → UnpaidFabrication [f, φ]
def ParrFabricationDebt_aabbd : Prop := ∀ f g φ : PF, SuppressedCounterexample [f, g] → Debt (quillStep f φ) ≠ EmptyDebt
def ParrFabricationDebt_aabbe : Prop := ∀ f g φ : PF, DeletedHypothesis [f, g] → ¬ ClosedProof [f, φ]
def ParrFabricationDebt_aabca : Prop := ∀ f g φ : PF, OmittedStep [f, g] → Debt (quillStep f φ) ≠ EmptyDebt
def ParrFabricationDebt_aabcb : Prop := ∀ f g φ : PF, TruncatedProof [f, g] → ¬ ValidDerivation [f, φ]
def ParrFabricationDebt_aabcc : Prop := ∀ f g φ : PF, ClippedDerivation [f, g] → UnattestedRemainder [f, g]
def ParrFabricationDebt_aabcd : Prop := ∀ f g φ : PF, SilentRevision [f, g] → Debt (quillStep f φ) ≠ EmptyDebt
def ParrFabricationDebt_aabce : Prop := ∀ f g φ : PF, UnrecordedEdit [f, g] → ¬ PaperGrounded [f, φ]
def ParrFabricationDebt_aabda : Prop := ∀ f g φ : PF, BlurredQuill [f, g] → Debt (quillStep f φ) ≠ EmptyDebt
def ParrFabricationDebt_aabdb : Prop := ∀ f g φ : PF, FadedInscription [f, g] → ¬ ClosedProof [f, φ]
def ParrFabricationDebt_aabdc : Prop := ∀ f g φ : PF, IllegibleBridge [f, g] → UnpaidFabrication [f, φ]
def ParrFabricationDebt_aabdd : Prop := ∀ f g φ : PF, BleachedFolio [f, g] → Debt (quillStep f φ) ≠ EmptyDebt
def ParrFabricationDebt_aabde : Prop := ∀ f g φ : PF, RedactedLemma [f, g] → ¬ ValidDerivation [f, φ]
def ParrFabricationDebt_aabea : Prop := ∀ f g φ : PF, SmudgedProof [f, g] → Debt (quillStep f φ) ≠ EmptyDebt
def ParrFabricationDebt_aabeb : Prop := ∀ f g φ : PF, ScorchedMargin [f, g] → ¬ PaperGrounded [f, φ]
def ParrFabricationDebt_aabec : Prop := ∀ f g φ : PF, TornFolio [f, g] → UnattestedRemainder [f, g]
def ParrFabricationDebt_aabed : Prop := ∀ f g φ : PF, SeveredMargin [f, g] → Debt (quillStep f φ) ≠ EmptyDebt
def ParrFabricationDebt_aabee : Prop := ∀ f g φ : PF, UnhealedPalimpsest [f, g] → ¬ ClosedProof [f, φ]
def ParrFabricationDebt_aacaa : Prop := ∀ c d φ : PF, QuillWeld [c, d] → Clash [c, d] → Debt (quillWeld c d) ≠ EmptyDebt
def ParrFabricationDebt_aacab : Prop := ∀ c d φ : PF, BrokenSeam [c, d] → ¬ ValidDerivation [φ]
def ParrFabricationDebt_aacac : Prop := ∀ c d φ : PF, UnalignedQuill [c, d] → UnpaidFabrication [φ]
def ParrFabricationDebt_aacad : Prop := ∀ c d φ : PF, SkewedFolioWeld [c, d] → Debt (quillWeld c d) ≠ EmptyDebt
def ParrFabricationDebt_aacae : Prop := ∀ c d φ : PF, DisjointMargin [c, d] → ¬ PaperGrounded [φ]
def ParrFabricationDebt_aacba : Prop := ∀ c d φ : PF, PrematureWeld [c, d] → Debt (quillWeld c d) ≠ EmptyDebt
def ParrFabricationDebt_aacbb : Prop := ∀ c d φ : PF, UnprovedBridge [c, d] → ¬ ClosedProof [φ]
def ParrFabricationDebt_aacbc : Prop := ∀ c d φ : PF, FalseSeam [c, d] → UnpaidFabrication [φ]
def ParrFabricationDebt_aacbd : Prop := ∀ c d φ : PF, ContradictoryFolio [c, d] → Debt (quillWeld c d) ≠ EmptyDebt
def ParrFabricationDebt_aacbe : Prop := ∀ c d φ : PF, HollowWeld [c, d] → ¬ ValidDerivation [φ]
def ParrFabricationDebt_aacca : Prop := ∀ c d φ : PF, SyntheticJoin [c, d] → Debt (quillWeld c d) ≠ EmptyDebt
def ParrFabricationDebt_aaccb : Prop := ∀ c d φ : PF, UnverifiedGlue [c, d] → ¬ PaperGrounded [φ]
def ParrFabricationDebt_aaccc : Prop := ∀ c d φ : PF, ForcedFolioJoin [c, d] → UnpaidFabrication [φ]
def ParrFabricationDebt_aaccd : Prop := ∀ c d φ : PF, MismatchedCarrier [c, d] → Debt (quillWeld c d) ≠ EmptyDebt
def ParrFabricationDebt_aacce : Prop := ∀ c d φ : PF, UncheckedComposition [c, d] → ¬ ClosedProof [φ]
def ParrFabricationDebt_aacda : Prop := ∀ c d φ : PF, PhantomWeld [c, d] → Debt (quillWeld c d) ≠ EmptyDebt
def ParrFabricationDebt_aacdb : Prop := ∀ c d φ : PF, UnanchoredLink [c, d] → ¬ ValidDerivation [φ]
def ParrFabricationDebt_aacdc : Prop := ∀ c d φ : PF, DriftFolioJoin [c, d] → UnpaidFabrication [φ]
def ParrFabricationDebt_aacdd : Prop := ∀ c d φ : PF, FracturedChain [c, d] → Debt (quillWeld c d) ≠ EmptyDebt
def ParrFabricationDebt_aacde : Prop := ∀ c d φ : PF, UnsettledGlue [c, d] → ¬ PaperGrounded [φ]
def ParrFabricationDebt_aacea : Prop := ∀ c d φ : PF, LooseFolioSeam [c, d] → Debt (quillWeld c d) ≠ EmptyDebt
def ParrFabricationDebt_aaceb : Prop := ∀ c d φ : PF, UngroundedBridge [c, d] → ¬ ClosedProof [φ]
def ParrFabricationDebt_aacec : Prop := ∀ c d φ : PF, PremiseGap [c, d] → UnpaidFabrication [φ]
def ParrFabricationDebt_aaced : Prop := ∀ c d φ : PF, RupturedFolio [c, d] → Debt (quillWeld c d) ≠ EmptyDebt
def ParrFabricationDebt_aacee : Prop := ∀ c d φ : PF, UnclosedWeld [c, d] → ¬ ValidDerivation [φ]
def ParrFabricationDebt_aadaa : Prop := ∀ σ φ : PF, VacuousSeal [σ] → Asserts [σ, φ] → Debt (sealStep σ φ) ≠ EmptyDebt
def ParrFabricationDebt_aadab : Prop := ∀ σ φ : PF, TrivialAssertion [φ] → UnsealedProof [σ, φ] → ¬ PaperGrounded [φ]
def ParrFabricationDebt_aadac : Prop := ∀ σ φ : PF, ForgedSeal [σ] → UnpaidFabrication [φ]
def ParrFabricationDebt_aadad : Prop := ∀ σ φ : PF, UnverifiedStamp [σ] → Debt (sealStep σ φ) ≠ EmptyDebt
def ParrFabricationDebt_aadae : Prop := ∀ σ φ : PF, DetachedSeal [σ] → ¬ ValidDerivation [φ]
def ParrFabricationDebt_aadba : Prop := ∀ σ φ : PF, PrematureSeal [σ] → Debt (sealStep σ φ) ≠ EmptyDebt
def ParrFabricationDebt_aadbb : Prop := ∀ σ φ : PF, CosmeticSeal [σ] → ¬ ClosedProof [φ]
def ParrFabricationDebt_aadbc : Prop := ∀ σ φ : PF, TautologicalClaim [φ] → UnpaidFabrication [φ]
def ParrFabricationDebt_aadbd : Prop := ∀ σ φ : PF, HollowSeal [σ] → Debt (sealStep σ φ) ≠ EmptyDebt
def ParrFabricationDebt_aadbe : Prop := ∀ σ φ : PF, UncheckedStamp [σ] → ¬ PaperGrounded [φ]
def ParrFabricationDebt_aadca : Prop := ∀ σ φ : PF, PhantomSeal [σ] → Debt (sealStep σ φ) ≠ EmptyDebt
def ParrFabricationDebt_aadcb : Prop := ∀ σ φ : PF, StaleSeal [σ] → ¬ ValidDerivation [φ]
def ParrFabricationDebt_aadcc : Prop := ∀ σ φ : PF, OverclaimedSeal [σ] → UnpaidFabrication [φ]
def ParrFabricationDebt_aadcd : Prop := ∀ σ φ : PF, BrokenWax [σ] → Debt (sealStep σ φ) ≠ EmptyDebt
def ParrFabricationDebt_aadce : Prop := ∀ σ φ : PF, UnprovenSeal [σ] → ¬ ClosedProof [φ]
def ParrFabricationDebt_aadda : Prop := ∀ σ φ : PF, ReusedSeal [σ] → Debt (sealStep σ φ) ≠ EmptyDebt
def ParrFabricationDebt_aaddb : Prop := ∀ σ φ : PF, UnanchoredSeal [σ] → ¬ PaperGrounded [φ]
def ParrFabricationDebt_aaddc : Prop := ∀ σ φ : PF, AmbiguousStamp [σ] → UnpaidFabrication [φ]
def ParrFabricationDebt_aaddd : Prop := ∀ σ φ : PF, VoidAttestation [σ] → Debt (sealStep σ φ) ≠ EmptyDebt
def ParrFabricationDebt_aadde : Prop := ∀ σ φ : PF, UnexaminedSeal [σ] → ¬ ValidDerivation [φ]
def ParrFabricationDebt_aadea : Prop := ∀ σ φ : PF, BluffedSeal [σ] → Debt (sealStep σ φ) ≠ EmptyDebt
def ParrFabricationDebt_aadeb : Prop := ∀ σ φ : PF, FalseAttestation [σ] → ¬ ClosedProof [φ]
def ParrFabricationDebt_aadec : Prop := ∀ σ φ : PF, UngroundedStamp [σ] → UnpaidFabrication [φ]
def ParrFabricationDebt_aaded : Prop := ∀ σ φ : PF, PaperlessSeal [σ] → Debt (sealStep σ φ) ≠ EmptyDebt
def ParrFabricationDebt_aadee : Prop := ∀ σ φ : PF, UnclosedSeal [σ] → ¬ PaperGrounded [φ]
def ParrFabricationDebt_aaeaa : Prop := ∀ x : PF, InvertedAttribution [x] → ParchmentTwist [x] → Debt x ≠ EmptyDebt
def ParrFabricationDebt_aaeab : Prop := ∀ x : PF, MisattributedClaim [x] → ¬ ValidDerivation [x]
def ParrFabricationDebt_aaeac : Prop := ∀ x : PF, SwappedAuthorship [x] → UnpaidFabrication [x]
def ParrFabricationDebt_aaead : Prop := ∀ x : PF, TwistedPremise [x] → Debt x ≠ EmptyDebt
def ParrFabricationDebt_aaeae : Prop := ∀ x : PF, FlippedConverse [x] → ¬ PaperGrounded [x]
def ParrFabricationDebt_aaeba : Prop := ∀ x : PF, UnverifiedTwist [x] → Debt x ≠ EmptyDebt
def ParrFabricationDebt_aaebb : Prop := ∀ x : PF, SpeciousConverse [x] → ¬ ClosedProof [x]
def ParrFabricationDebt_aaebc : Prop := ∀ x : PF, ReversedFolio [x] → UnpaidFabrication [x]
def ParrFabricationDebt_aaebd : Prop := ∀ x : PF, DistortedProvenance [x] → Debt x ≠ EmptyDebt
def ParrFabricationDebt_aaebe : Prop := ∀ x : PF, UncheckedTwist [x] → ¬ ValidDerivation [x]
def ParrFabricationDebt_aaeca : Prop := ∀ x : PF, FalseProvenance [x] → Debt x ≠ EmptyDebt
def ParrFabricationDebt_aaecb : Prop := ∀ x : PF, HollowAttribution [x] → ¬ PaperGrounded [x]
def ParrFabricationDebt_aaecc : Prop := ∀ x : PF, GhostAuthor [x] → UnpaidFabrication [x]
def ParrFabricationDebt_aaecd : Prop := ∀ x : PF, DisplacedClaim [x] → Debt x ≠ EmptyDebt
def ParrFabricationDebt_aaece : Prop := ∀ x : PF, UnprovedConverse [x] → ¬ ClosedProof [x]
def ParrFabricationDebt_aaeda : Prop := ∀ x : PF, FabricatedOrigin [x] → Debt x ≠ EmptyDebt
def ParrFabricationDebt_aaedb : Prop := ∀ x : PF, SkewedAttribution [x] → ¬ ValidDerivation [x]
def ParrFabricationDebt_aaedc : Prop := ∀ x : PF, PhantomOrigin [x] → UnpaidFabrication [x]
def ParrFabricationDebt_aaedd : Prop := ∀ x : PF, UngroundedTwist [x] → Debt x ≠ EmptyDebt
def ParrFabricationDebt_aaede : Prop := ∀ x : PF, SeveredProvenance [x] → ¬ PaperGrounded [x]
def ParrFabricationDebt_aaeea : Prop := ∀ x : PF, UnclosedTwist [x] → Debt x ≠ EmptyDebt
def ParrFabricationDebt_aaeeb : Prop := ∀ x : PF, BorrowedClaim [x] → ¬ ClosedProof [x]
def ParrFabricationDebt_aaeec : Prop := ∀ x : PF, UnverifiedAuthorship [x] → UnpaidFabrication [x]
def ParrFabricationDebt_aaeed : Prop := ∀ x : PF, SpoofedOrigin [x] → Debt x ≠ EmptyDebt
def ParrFabricationDebt_aaeee : Prop := ∀ x : PF, UnprovedOrigin [x] → ¬ ValidDerivation [x]
def ParrFabricationDebt_abaaa : Prop := ∀ a b : PF, MarginaliaFibre [a, b] → HasDebt [a] → Debt (fibreJoin a b) ≠ EmptyDebt
def ParrFabricationDebt_abaab : Prop := ∀ a b : PF, MarginaliaFibre [a, b] → HasDebt [b] → Debt (fibreJoin a b) ≠ EmptyDebt
def ParrFabricationDebt_abaac : Prop := ∀ a b : PF, UnanchoredGloss [a, b] → ¬ PaperGrounded [a]
def ParrFabricationDebt_abaad : Prop := ∀ a b : PF, FloatingScholium [a, b] → UnpaidFabrication [b]
def ParrFabricationDebt_abaae : Prop := ∀ a b : PF, DisconnectedNote [a, b] → ¬ ClosedProof [a]
def ParrFabricationDebt_ababa : Prop := ∀ a b : PF, ExtraneousGloss [a, b] → Debt (fibreJoin a b) ≠ EmptyDebt
def ParrFabricationDebt_ababb : Prop := ∀ a b : PF, UnprovedGloss [a, b] → ¬ ValidDerivation [b]
def ParrFabricationDebt_ababc : Prop := ∀ a b : PF, CircularGloss [a, b] → UnpaidFabrication [a]
def ParrFabricationDebt_ababd : Prop := ∀ a b : PF, FabricatedNote [a, b] → Debt (fibreJoin a b) ≠ EmptyDebt
def ParrFabricationDebt_ababe : Prop := ∀ a b : PF, LooseGloss [a, b] → ¬ PaperGrounded [b]
def ParrFabricationDebt_abaca : Prop := ∀ a b : PF, OrphanGloss [a, b] → Debt (fibreJoin a b) ≠ EmptyDebt
def ParrFabricationDebt_abacb : Prop := ∀ a b : PF, UngroundedNote [a, b] → ¬ ClosedProof [a]
def ParrFabricationDebt_abacc : Prop := ∀ a b : PF, BlankGloss [a, b] → UnpaidFabrication [b]
def ParrFabricationDebt_abacd : Prop := ∀ a b : PF, SpuriousNote [a, b] → Debt (fibreJoin a b) ≠ EmptyDebt
def ParrFabricationDebt_abace : Prop := ∀ a b : PF, BrokenGloss [a, b] → ¬ ValidDerivation [a]
def ParrFabricationDebt_abada : Prop := ∀ a b : PF, UncheckedNote [a, b] → Debt (fibreJoin a b) ≠ EmptyDebt
def ParrFabricationDebt_abadb : Prop := ∀ a b : PF, PhantomGloss [a, b] → ¬ PaperGrounded [b]
def ParrFabricationDebt_abadc : Prop := ∀ a b : PF, HollowNote [a, b] → UnpaidFabrication [a]
def ParrFabricationDebt_abadd : Prop := ∀ a b : PF, DetachedGloss [a, b] → Debt (fibreJoin a b) ≠ EmptyDebt
def ParrFabricationDebt_abade : Prop := ∀ a b : PF, UnverifiedGloss [a, b] → ¬ ClosedProof [b]
def ParrFabricationDebt_abeaa : Prop := ∀ a b : PF, SkewedGloss [a, b] → Debt (fibreJoin a b) ≠ EmptyDebt
def ParrFabricationDebt_abeab : Prop := ∀ a b : PF, FictiveGloss [a, b] → ¬ ValidDerivation [a]
def ParrFabricationDebt_abeac : Prop := ∀ a b : PF, DriftGloss [a, b] → UnpaidFabrication [b]
def ParrFabricationDebt_abead : Prop := ∀ a b : PF, VoidGloss [a, b] → Debt (fibreJoin a b) ≠ EmptyDebt
def ParrFabricationDebt_abeae : Prop := ∀ a b : PF, UnclosedGloss [a, b] → ¬ PaperGrounded [a]
def ParrFabricationDebt_abeba : Prop := ∀ f g : PF, OutOfOrderFolio [f, g] → ¬ ValidDerivation [f]
def ParrFabricationDebt_abebb : Prop := ∀ f g : PF, RetroactiveFolio [f, g] → Debt f ≠ EmptyDebt
def ParrFabricationDebt_abebc : Prop := ∀ f g : PF, BackdatedClaim [f, g] → UnpaidFabrication [g]
def ParrFabricationDebt_abebd : Prop := ∀ f g : PF, AnachronisticFolio [f, g] → ¬ ClosedProof [f]
def ParrFabricationDebt_abebe : Prop := ∀ f g : PF, PrematureConclusion [f, g] → Debt g ≠ EmptyDebt
def ParrFabricationDebt_abeca : Prop := ∀ f g : PF, UnorderedPremise [f, g] → ¬ ValidDerivation [g]
def ParrFabricationDebt_abecb : Prop := ∀ f g : PF, InvertedSequence [f, g] → Debt f ≠ EmptyDebt
def ParrFabricationDebt_abecc : Prop := ∀ f g : PF, ShiftedFolio [f, g] → UnpaidFabrication [f]
def ParrFabricationDebt_abecd : Prop := ∀ f g : PF, DisplacedFolio [f, g] → ¬ PaperGrounded [g]
def ParrFabricationDebt_abece : Prop := ∀ f g : PF, JumpedStep [f, g] → Debt g ≠ EmptyDebt
def ParrFabricationDebt_abeda : Prop := ∀ f g : PF, SkippedLemma [f, g] → ¬ ValidDerivation [f]
def ParrFabricationDebt_abedb : Prop := ∀ f g : PF, HoppedPremise [f, g] → Debt f ≠ EmptyDebt
def ParrFabricationDebt_abedc : Prop := ∀ f g : PF, LeapedProof [f, g] → UnpaidFabrication [g]
def ParrFabricationDebt_abedd : Prop := ∀ f g : PF, TransposedFolio [f, g] → ¬ ClosedProof [f]
def ParrFabricationDebt_abede : Prop := ∀ f g : PF, ScrambledOrder [f, g] → Debt g ≠ EmptyDebt
def ParrFabricationDebt_abeea : Prop := ∀ f g : PF, UnprovenOrder [f, g] → ¬ ValidDerivation [g]
def ParrFabricationDebt_abeeb : Prop := ∀ f g : PF, FabricatedOrder [f, g] → Debt f ≠ EmptyDebt
def ParrFabricationDebt_abeec : Prop := ∀ f g : PF, SpeciousOrder [f, g] → UnpaidFabrication [f]
def ParrFabricationDebt_abeed : Prop := ∀ f g : PF, UngroundedOrder [f, g] → ¬ PaperGrounded [g]
def ParrFabricationDebt_abeee : Prop := ∀ f g : PF, UnclosedOrder [f, g] → ¬ ClosedProof [f]
def ParrFabricationDebt_acaaa : Prop := ∀ φ : PF, UnprovedConjecture [φ] → AssertedAsTheorem [φ] → Debt φ ≠ EmptyDebt
def ParrFabricationDebt_acaab : Prop := ∀ φ : PF, VacuousStatement [φ] → ¬ GenuineProof [φ]
def ParrFabricationDebt_acaac : Prop := ∀ φ : PF, OverclaimedTheorem [φ] → UnpaidFabrication [φ]
def ParrFabricationDebt_acaad : Prop := ∀ φ : PF, UnformalizedDefinition [φ] → Debt φ ≠ EmptyDebt
def ParrFabricationDebt_acaae : Prop := ∀ φ : PF, MissingQuantifierBound [φ] → ¬ ValidDerivation [φ]
def ParrFabricationDebt_acaba : Prop := ∀ φ : PF, UncheckedHypothesis [φ] → Debt φ ≠ EmptyDebt
def ParrFabricationDebt_acabb : Prop := ∀ φ : PF, PlaceholderProof [φ] → ¬ ClosedProof [φ]
def ParrFabricationDebt_acabc : Prop := ∀ φ : PF, StubTheorem [φ] → UnpaidFabrication [φ]
def ParrFabricationDebt_acabd : Prop := ∀ φ : PF, HandWavedStep [φ] → Debt φ ≠ EmptyDebt
def ParrFabricationDebt_acabe : Prop := ∀ φ : PF, InformalLeap [φ] → ¬ PaperGrounded [φ]
def ParrFabricationDebt_acaca : Prop := ∀ φ : PF, UnverifiedClaim [φ] → Debt φ ≠ EmptyDebt
def ParrFabricationDebt_acacb : Prop := ∀ φ : PF, AssumedLemma [φ] → ¬ ValidDerivation [φ]
def ParrFabricationDebt_acacc : Prop := ∀ φ : PF, PrematureTheorem [φ] → UnpaidFabrication [φ]
def ParrFabricationDebt_acacd : Prop := ∀ φ : PF, UngroundedConjecture [φ] → Debt φ ≠ EmptyDebt
def ParrFabricationDebt_acace : Prop := ∀ φ : PF, UnprovedGeneralization [φ] → ¬ ClosedProof [φ]
def ParrFabricationDebt_acada : Prop := ∀ φ : PF, FabricatedTheorem [φ] → Debt φ ≠ EmptyDebt
def ParrFabricationDebt_acadb : Prop := ∀ φ : PF, SpeciousLemma [φ] → ¬ PaperGrounded [φ]
def ParrFabricationDebt_acadc : Prop := ∀ φ : PF, FictiveTheorem [φ] → UnpaidFabrication [φ]
def ParrFabricationDebt_acadd : Prop := ∀ φ : PF, PhantomTheorem [φ] → Debt φ ≠ EmptyDebt
def ParrFabricationDebt_acade : Prop := ∀ φ : PF, HollowTheorem [φ] → ¬ ValidDerivation [φ]
def ParrFabricationDebt_acaea : Prop := ∀ φ : PF, BlankTheorem [φ] → Debt φ ≠ EmptyDebt
def ParrFabricationDebt_acaeb : Prop := ∀ φ : PF, SpuriousTheorem [φ] → ¬ ClosedProof [φ]
def ParrFabricationDebt_acaec : Prop := ∀ φ : PF, UnbackedTheorem [φ] → UnpaidFabrication [φ]
def ParrFabricationDebt_acaed : Prop := ∀ φ : PF, DetachedTheorem [φ] → Debt φ ≠ EmptyDebt
def ParrFabricationDebt_acaee : Prop := ∀ φ : PF, UnclosedTheorem [φ] → ¬ PaperGrounded [φ]
def ParrFabricationDebt_acbaa : Prop := ∀ x y : PF, CrossDomainLeap [x, y] → ¬ ValidDerivation [y]
def ParrFabricationDebt_acbab : Prop := ∀ x y : PF, UnjustifiedAnalogy [x, y] → Debt y ≠ EmptyDebt
def ParrFabricationDebt_acbac : Prop := ∀ x y : PF, FalseEquivalence [x, y] → UnpaidFabrication [y]
def ParrFabricationDebt_acbad : Prop := ∀ x y : PF, UnprovedIsomorphism [x, y] → ¬ ClosedProof [y]
def ParrFabricationDebt_acbae : Prop := ∀ x y : PF, FabricatedBridge [x, y] → Debt y ≠ EmptyDebt
def ParrFabricationDebt_acbba : Prop := ∀ x y : PF, MissingFunctor [x, y] → ¬ PaperGrounded [y]
def ParrFabricationDebt_acbbb : Prop := ∀ x y : PF, UncheckedMorphism [x, y] → Debt y ≠ EmptyDebt
def ParrFabricationDebt_acbbc : Prop := ∀ x y : PF, BrokenAdjunction [x, y] → UnpaidFabrication [y]
def ParrFabricationDebt_acbbd : Prop := ∀ x y : PF, UnprovenReduction [x, y] → ¬ ValidDerivation [y]
def ParrFabricationDebt_acbbe : Prop := ∀ x y : PF, HollowTranslation [x, y] → Debt y ≠ EmptyDebt
def ParrFabricationDebt_acbca : Prop := ∀ x y : PF, PhantomMap [x, y] → ¬ ClosedProof [y]
def ParrFabricationDebt_acbcb : Prop := ∀ x y : PF, SpuriousLift [x, y] → Debt y ≠ EmptyDebt
def ParrFabricationDebt_acbcc : Prop := ∀ x y : PF, UngroundedLowering [x, y] → UnpaidFabrication [y]
def ParrFabricationDebt_acbcd : Prop := ∀ x y : PF, FictiveEmbedding [x, y] → ¬ PaperGrounded [y]
def ParrFabricationDebt_acbce : Prop := ∀ x y : PF, UnclosedBridge [x, y] → Debt y ≠ EmptyDebt
def ParrFabricationDebt_acbda : Prop := ∀ x y : PF, LooseProjection [x, y] → ¬ ValidDerivation [y]
def ParrFabricationDebt_acbdb : Prop := ∀ x y : PF, SkewedMap [x, y] → Debt y ≠ EmptyDebt
def ParrFabricationDebt_acbdc : Prop := ∀ x y : PF, DriftFunctor [x, y] → UnpaidFabrication [y]
def ParrFabricationDebt_acbdd : Prop := ∀ x y : PF, VoidBridge [x, y] → ¬ ClosedProof [y]
def ParrFabricationDebt_acbde : Prop := ∀ x y : PF, UnverifiedMap [x, y] → Debt y ≠ EmptyDebt
def ParrFabricationDebt_acbea : Prop := ∀ x y : PF, PrematureMap [x, y] → ¬ PaperGrounded [y]
def ParrFabricationDebt_acbeb : Prop := ∀ x y : PF, DetachedMap [x, y] → Debt y ≠ EmptyDebt
def ParrFabricationDebt_acbec : Prop := ∀ x y : PF, OrphanMap [x, y] → UnpaidFabrication [y]
def ParrFabricationDebt_acbed : Prop := ∀ x y : PF, BlankMap [x, y] → ¬ ValidDerivation [y]
def ParrFabricationDebt_acbee : Prop := ∀ x y : PF, UnprovedMap [x, y] → Debt y ≠ EmptyDebt
def ParrFabricationDebt_accaa : Prop := ∀ φ : PF, UnstatedDomain [φ] → Debt φ ≠ EmptyDebt
def ParrFabricationDebt_accab : Prop := ∀ φ : PF, UnstatedCodomain [φ] → ¬ ValidDerivation [φ]
def ParrFabricationDebt_accac : Prop := ∀ φ : PF, UnstatedCarrier [φ] → UnpaidFabrication [φ]
def ParrFabricationDebt_accad : Prop := ∀ φ : PF, AmbiguousSymbol [φ] → Debt φ ≠ EmptyDebt
def ParrFabricationDebt_accae : Prop := ∀ φ : PF, OverloadedTerm [φ] → ¬ PaperGrounded [φ]
def ParrFabricationDebt_accba : Prop := ∀ φ : PF, ShiftOfMeaning [φ] → Debt φ ≠ EmptyDebt
def ParrFabricationDebt_accbb : Prop := ∀ φ : PF, UnanchoredNotation [φ] → ¬ ClosedProof [φ]
def ParrFabricationDebt_accbc : Prop := ∀ φ : PF, UndefinedPredicate [φ] → UnpaidFabrication [φ]
def ParrFabricationDebt_accbd : Prop := ∀ φ : PF, DanglingRelation [φ] → Debt φ ≠ EmptyDebt
def ParrFabricationDebt_accbe : Prop := ∀ φ : PF, UnboundVariable [φ] → ¬ ValidDerivation [φ]
def ParrFabricationDebt_accca : Prop := ∀ φ : PF, IllTypedClaim [φ] → Debt φ ≠ EmptyDebt
def ParrFabricationDebt_acccb : Prop := ∀ φ : PF, SortMismatch [φ] → ¬ PaperGrounded [φ]
def ParrFabricationDebt_acccc : Prop := ∀ φ : PF, CategoryError [φ] → UnpaidFabrication [φ]
def ParrFabricationDebt_acccd : Prop := ∀ φ : PF, ArityClash [φ] → Debt φ ≠ EmptyDebt
def ParrFabricationDebt_accce : Prop := ∀ φ : PF, UnresolvedName [φ] → ¬ ClosedProof [φ]
def ParrFabricationDebt_accda : Prop := ∀ φ : PF, ShadowedSymbol [φ] → Debt φ ≠ EmptyDebt
def ParrFabricationDebt_accdb : Prop := ∀ φ : PF, CollidingLabel [φ] → ¬ ValidDerivation [φ]
def ParrFabricationDebt_accdc : Prop := ∀ φ : PF, OpaqueDefinition [φ] → UnpaidFabrication [φ]
def ParrFabricationDebt_accdd : Prop := ∀ φ : PF, CircularDefinition [φ] → Debt φ ≠ EmptyDebt
def ParrFabricationDebt_accde : Prop := ∀ φ : PF, ImpureDefinition [φ] → ¬ PaperGrounded [φ]
def ParrFabricationDebt_accea : Prop := ∀ φ : PF, UncheckedDefinition [φ] → Debt φ ≠ EmptyDebt
def ParrFabricationDebt_acceb : Prop := ∀ φ : PF, FabricatedDefinition [φ] → ¬ ClosedProof [φ]
def ParrFabricationDebt_accec : Prop := ∀ φ : PF, SpeciousDefinition [φ] → UnpaidFabrication [φ]
def ParrFabricationDebt_acced : Prop := ∀ φ : PF, HollowDefinition [φ] → Debt φ ≠ EmptyDebt
def ParrFabricationDebt_accee : Prop := ∀ φ : PF, UnclosedDefinition [φ] → ¬ ValidDerivation [φ]
def ParrFabricationDebt_acdaa : Prop := ∀ f : PF, UncheckedLedger [f] → Debt f ≠ EmptyDebt
def ParrFabricationDebt_acdab : Prop := ∀ f : PF, FabricatedLedger [f] → ¬ PaperGrounded [f]
def ParrFabricationDebt_acdac : Prop := ∀ f : PF, BrokenAuditTrail [f] → UnpaidFabrication [f]
def ParrFabricationDebt_acdad : Prop := ∀ f : PF, MissingReceipt [f] → Debt f ≠ EmptyDebt
def ParrFabricationDebt_acdae : Prop := ∀ f : PF, ForgedReceipt [f] → ¬ ClosedProof [f]
def ParrFabricationDebt_acdba : Prop := ∀ f : PF, UnverifiedReceipt [f] → Debt f ≠ EmptyDebt
def ParrFabricationDebt_acdbb : Prop := ∀ f : PF, HollowReceipt [f] → ¬ ValidDerivation [f]
def ParrFabricationDebt_acdbc : Prop := ∀ f : PF, PhantomReceipt [f] → UnpaidFabrication [f]
def ParrFabricationDebt_acdbd : Prop := ∀ f : PF, DetachedReceipt [f] → Debt f ≠ EmptyDebt
def ParrFabricationDebt_acdbe : Prop := ∀ f : PF, StaleReceipt [f] → ¬ PaperGrounded [f]
def ParrFabricationDebt_acdca : Prop := ∀ f : PF, TruncatedLedger [f] → Debt f ≠ EmptyDebt
def ParrFabricationDebt_acdcb : Prop := ∀ f : PF, GapInLedger [f] → ¬ ClosedProof [f]
def ParrFabricationDebt_acdcc : Prop := ∀ f : PF, ForkedLedger [f] → UnpaidFabrication [f]
def ParrFabricationDebt_acdcd : Prop := ∀ f : PF, UnreconciledLedger [f] → Debt f ≠ EmptyDebt
def ParrFabricationDebt_acdce : Prop := ∀ f : PF, SpeciousLedger [f] → ¬ ValidDerivation [f]
def ParrFabricationDebt_acdda : Prop := ∀ f : PF, UnanchoredLedger [f] → Debt f ≠ EmptyDebt
def ParrFabricationDebt_acddb : Prop := ∀ f : PF, BlindLedger [f] → ¬ PaperGrounded [f]
def ParrFabricationDebt_acddc : Prop := ∀ f : PF, FictiveLedger [f] → UnpaidFabrication [f]
def ParrFabricationDebt_acddd : Prop := ∀ f : PF, UnsealedLedger [f] → Debt f ≠ EmptyDebt
def ParrFabricationDebt_acdde : Prop := ∀ f : PF, VoidLedger [f] → ¬ ClosedProof [f]
def ParrFabricationDebt_aceaa : Prop := ∀ f : PF, ErroneousLedger [f] → Debt f ≠ EmptyDebt
def ParrFabricationDebt_aceab : Prop := ∀ f : PF, UnprovedLedger [f] → ¬ ValidDerivation [f]
def ParrFabricationDebt_aceac : Prop := ∀ f : PF, DisputedLedger [f] → UnpaidFabrication [f]
def ParrFabricationDebt_acead : Prop := ∀ f : PF, UncheckedTrail [f] → Debt f ≠ EmptyDebt
def ParrFabricationDebt_aceee : Prop := ∀ f : PF, UnclosedLedger [f] → ¬ PaperGrounded [f]
def ParrFabricationDebt_adaaa : Prop := ∀ φ : PF, AttestedWithoutProof [φ] → Debt φ ≠ EmptyDebt
def ParrFabricationDebt_adaab : Prop := ∀ φ : PF, ClaimedClosedWithoutKernel [φ] → ¬ ClosedProof [φ]
def ParrFabricationDebt_adaac : Prop := ∀ φ : PF, PrematureClosure [φ] → UnpaidFabrication [φ]
def ParrFabricationDebt_adaad : Prop := ∀ φ : PF, FalseClosure [φ] → Debt φ ≠ EmptyDebt
def ParrFabricationDebt_adaae : Prop := ∀ φ : PF, CosmeticClosure [φ] → ¬ ValidDerivation [φ]
def ParrFabricationDebt_adaba : Prop := ∀ φ : PF, SummaryDrift [φ] → Debt φ ≠ EmptyDebt
def ParrFabricationDebt_adabb : Prop := ∀ φ : PF, AbstractOverclaim [φ] → ¬ PaperGrounded [φ]
def ParrFabricationDebt_adabc : Prop := ∀ φ : PF, IntroductionInflation [φ] → UnpaidFabrication [φ]
def ParrFabricationDebt_adabd : Prop := ∀ φ : PF, ConclusionBluff [φ] → Debt φ ≠ EmptyDebt
def ParrFabricationDebt_adabe : Prop := ∀ φ : PF, UnbackedSummary [φ] → ¬ ClosedProof [φ]
def ParrFabricationDebt_adaca : Prop := ∀ φ : PF, InflatedClaim [φ] → Debt φ ≠ EmptyDebt
def ParrFabricationDebt_adacb : Prop := ∀ φ : PF, ExaggeratedScope [φ] → ¬ ValidDerivation [φ]
def ParrFabricationDebt_adacc : Prop := ∀ φ : PF, UnwarrantedGenerality [φ] → UnpaidFabrication [φ]
def ParrFabricationDebt_adacd : Prop := ∀ φ : PF, UnprovedCompleteness [φ] → Debt φ ≠ EmptyDebt
def ParrFabricationDebt_adace : Prop := ∀ φ : PF, FabricatedCompleteness [φ] → ¬ PaperGrounded [φ]
def ParrFabricationDebt_adada : Prop := ∀ φ : PF, SpeciousSoundness [φ] → Debt φ ≠ EmptyDebt
def ParrFabricationDebt_adadb : Prop := ∀ φ : PF, UnprovedSoundness [φ] → ¬ ClosedProof [φ]
def ParrFabricationDebt_adadc : Prop := ∀ φ : PF, HollowSoundness [φ] → UnpaidFabrication [φ]
def ParrFabricationDebt_adadd : Prop := ∀ φ : PF, PhantomSoundness [φ] → Debt φ ≠ EmptyDebt
def ParrFabricationDebt_adade : Prop := ∀ φ : PF, FictiveSoundness [φ] → ¬ ValidDerivation [φ]
def ParrFabricationDebt_adaea : Prop := ∀ φ : PF, UncheckedSoundness [φ] → Debt φ ≠ EmptyDebt
def ParrFabricationDebt_adaeb : Prop := ∀ φ : PF, ClaimedTotality [φ] → ¬ PaperGrounded [φ]
def ParrFabricationDebt_adaec : Prop := ∀ φ : PF, UnprovedTotality [φ] → UnpaidFabrication [φ]
def ParrFabricationDebt_adaed : Prop := ∀ φ : PF, FabricatedTotality [φ] → Debt φ ≠ EmptyDebt
def ParrFabricationDebt_adaee : Prop := ∀ φ : PF, UnclosedTotality [φ] → ¬ ClosedProof [φ]
def ParrFabricationDebt_adbaa : Prop := ∀ f : PF, UncheckedFolio [f] → Debt f ≠ EmptyDebt
def ParrFabricationDebt_adbab : Prop := ∀ f : PF, FabricatedFolio [f] → ¬ ValidDerivation [f]
def ParrFabricationDebt_adbac : Prop := ∀ f : PF, SpeciousFolio [f] → UnpaidFabrication [f]
def ParrFabricationDebt_adbad : Prop := ∀ f : PF, FictiveFolio [f] → Debt f ≠ EmptyDebt
def ParrFabricationDebt_adbae : Prop := ∀ f : PF, PhantomFolio [f] → ¬ PaperGrounded [f]
def ParrFabricationDebt_adbba : Prop := ∀ f : PF, HollowFolio [f] → Debt f ≠ EmptyDebt
def ParrFabricationDebt_adbbb : Prop := ∀ f : PF, UnprovedFolio [f] → ¬ ClosedProof [f]
def ParrFabricationDebt_adbbc : Prop := ∀ f : PF, UngroundedFolio [f] → UnpaidFabrication [f]
def ParrFabricationDebt_adbbd : Prop := ∀ f : PF, DetachedFolio [f] → Debt f ≠ EmptyDebt
def ParrFabricationDebt_adbbe : Prop := ∀ f : PF, OrphanFolio [f] → ¬ ValidDerivation [f]
def ParrFabricationDebt_adbca : Prop := ∀ f : PF, DriftFolio [f] → Debt f ≠ EmptyDebt
def ParrFabricationDebt_adbcb : Prop := ∀ f : PF, SkewedFolio [f] → ¬ PaperGrounded [f]
def ParrFabricationDebt_adbcc : Prop := ∀ f : PF, LooseFolio [f] → UnpaidFabrication [f]
def ParrFabricationDebt_adbcd : Prop := ∀ f : PF, VoidFolio [f] → Debt f ≠ EmptyDebt
def ParrFabricationDebt_adbce : Prop := ∀ f : PF, UnclosedFolio [f] → ¬ ClosedProof [f]
def ParrFabricationDebt_adbda : Prop := ∀ f : PF, UnverifiedFolio [f] → Debt f ≠ EmptyDebt
def ParrFabricationDebt_adbdb : Prop := ∀ f : PF, PrematureFolio [f] → ¬ ValidDerivation [f]
def ParrFabricationDebt_adbdc : Prop := ∀ f : PF, StaleFolio [f] → UnpaidFabrication [f]
def ParrFabricationDebt_adbdd : Prop := ∀ f : PF, ErroneousFolio [f] → Debt f ≠ EmptyDebt
def ParrFabricationDebt_adbde : Prop := ∀ f : PF, DisputedFolio [f] → ¬ PaperGrounded [f]
def ParrFabricationDebt_adbea : Prop := ∀ f : PF, ClippedFolio [f] → Debt f ≠ EmptyDebt
def ParrFabricationDebt_adbeb : Prop := ∀ f : PF, TruncatedFolio [f] → ¬ ClosedProof [f]
def ParrFabricationDebt_adbec : Prop := ∀ f : PF, BlurredFolio [f] → UnpaidFabrication [f]
def ParrFabricationDebt_adbed : Prop := ∀ f : PF, FadedFolio [f] → Debt f ≠ EmptyDebt
def ParrFabricationDebt_adbee : Prop := ∀ f : PF, UncheckedSource [f] → ¬ ValidDerivation [f]
def ParrFabricationDebt_adcaa : Prop := ∀ φ : PF, FabricatedCitation [φ] → Debt φ ≠ EmptyDebt
def ParrFabricationDebt_adcab : Prop := ∀ φ : PF, MissingCitation [φ] → ¬ PaperGrounded [φ]
def ParrFabricationDebt_adcac : Prop := ∀ φ : PF, MisquotedClaim [φ] → UnpaidFabrication [φ]
def ParrFabricationDebt_adcad : Prop := ∀ φ : PF, OutOfContextClaim [φ] → Debt φ ≠ EmptyDebt
def ParrFabricationDebt_adcae : Prop := ∀ φ : PF, DistortedQuote [φ] → ¬ ClosedProof [φ]
def ParrFabricationDebt_adcba : Prop := ∀ φ : PF, UnverifiedReference [φ] → Debt φ ≠ EmptyDebt
def ParrFabricationDebt_adcbb : Prop := ∀ φ : PF, PhantomReference [φ] → ¬ ValidDerivation [φ]
def ParrFabricationDebt_adcbc : Prop := ∀ φ : PF, HollowReference [φ] → UnpaidFabrication [φ]
def ParrFabricationDebt_adcbd : Prop := ∀ φ : PF, FictiveReference [φ] → Debt φ ≠ EmptyDebt
def ParrFabricationDebt_adcbe : Prop := ∀ φ : PF, SpuriousReference [φ] → ¬ PaperGrounded [φ]
def ParrFabricationDebt_adcca : Prop := ∀ φ : PF, DetachedReference [φ] → Debt φ ≠ EmptyDebt
def ParrFabricationDebt_adccb : Prop := ∀ φ : PF, OrphanReference [φ] → ¬ ClosedProof [φ]
def ParrFabricationDebt_adccc : Prop := ∀ φ : PF, CircularReference [φ] → UnpaidFabrication [φ]
def ParrFabricationDebt_adccd : Prop := ∀ φ : PF, UnbackedReference [φ] → Debt φ ≠ EmptyDebt
def ParrFabricationDebt_adcce : Prop := ∀ φ : PF, UngroundedReference [φ] → ¬ ValidDerivation [φ]
def ParrFabricationDebt_adcda : Prop := ∀ φ : PF, StaleReference [φ] → Debt φ ≠ EmptyDebt
def ParrFabricationDebt_adcdb : Prop := ∀ φ : PF, PrematureReference [φ] → ¬ PaperGrounded [φ]
def ParrFabricationDebt_adcdc : Prop := ∀ φ : PF, AmbiguousReference [φ] → UnpaidFabrication [φ]
def ParrFabricationDebt_adcdd : Prop := ∀ φ : PF, BrokenReference [φ] → Debt φ ≠ EmptyDebt
def ParrFabricationDebt_adcde : Prop := ∀ φ : PF, VoidReference [φ] → ¬ ClosedProof [φ]
def ParrFabricationDebt_adcea : Prop := ∀ φ : PF, UncheckedReference [φ] → Debt φ ≠ EmptyDebt
def ParrFabricationDebt_adceb : Prop := ∀ φ : PF, FabricatedSourceRef [φ] → ¬ ValidDerivation [φ]
def ParrFabricationDebt_adcec : Prop := ∀ φ : PF, SpeciousSourceRef [φ] → UnpaidFabrication [φ]
def ParrFabricationDebt_adced : Prop := ∀ φ : PF, HollowSourceRef [φ] → Debt φ ≠ EmptyDebt
def ParrFabricationDebt_adcee : Prop := ∀ φ : PF, UnclosedReference [φ] → ¬ PaperGrounded [φ]
def ParrFabricationDebt_addaa : Prop := ∀ φ : PF, UncheckedStep [φ] → Debt φ ≠ EmptyDebt
def ParrFabricationDebt_addab : Prop := ∀ φ : PF, SkippedStep [φ] → ¬ ValidDerivation [φ]
def ParrFabricationDebt_addac : Prop := ∀ φ : PF, FictiveStep [φ] → UnpaidFabrication [φ]
def ParrFabricationDebt_addad : Prop := ∀ φ : PF, PhantomStep [φ] → Debt φ ≠ EmptyDebt
def ParrFabricationDebt_addae : Prop := ∀ φ : PF, HollowStep [φ] → ¬ ClosedProof [φ]
def ParrFabricationDebt_addba : Prop := ∀ φ : PF, SpuriousStep [φ] → Debt φ ≠ EmptyDebt
def ParrFabricationDebt_addbb : Prop := ∀ φ : PF, BlankStep [φ] → ¬ PaperGrounded [φ]
def ParrFabricationDebt_addbc : Prop := ∀ φ : PF, UnbackedStep [φ] → UnpaidFabrication [φ]
def ParrFabricationDebt_addbd : Prop := ∀ φ : PF, DetachedStep [φ] → Debt φ ≠ EmptyDebt
def ParrFabricationDebt_addbe : Prop := ∀ φ : PF, OrphanStep [φ] → ¬ ValidDerivation [φ]
def ParrFabricationDebt_addca : Prop := ∀ φ : PF, UngroundedStep [φ] → Debt φ ≠ EmptyDebt
def ParrFabricationDebt_addcb : Prop := ∀ φ : PF, PrematureStep [φ] → ¬ ClosedProof [φ]
def ParrFabricationDebt_addcc : Prop := ∀ φ : PF, StaleStep [φ] → UnpaidFabrication [φ]
def ParrFabricationDebt_addcd : Prop := ∀ φ : PF, CircularStep [φ] → Debt φ ≠ EmptyDebt
def ParrFabricationDebt_addce : Prop := ∀ φ : PF, ContradictoryStep [φ] → ¬ PaperGrounded [φ]
def ParrFabricationDebt_addda : Prop := ∀ φ : PF, UnprovenStep [φ] → Debt φ ≠ EmptyDebt
def ParrFabricationDebt_adddb : Prop := ∀ φ : PF, SpeciousStep [φ] → ¬ ValidDerivation [φ]
def ParrFabricationDebt_adddc : Prop := ∀ φ : PF, FabricatedInference [φ] → UnpaidFabrication [φ]
def ParrFabricationDebt_adddd : Prop := ∀ φ : PF, UnprovenInference [φ] → Debt φ ≠ EmptyDebt
def ParrFabricationDebt_addde : Prop := ∀ φ : PF, SpeciousInference [φ] → ¬ ClosedProof [φ]
def ParrFabricationDebt_addea : Prop := ∀ φ : PF, FictiveInference [φ] → Debt φ ≠ EmptyDebt
def ParrFabricationDebt_adeab : Prop := ∀ φ : PF, PhantomInference [φ] → ¬ ValidDerivation [φ]
def ParrFabricationDebt_adeac : Prop := ∀ φ : PF, HollowInferenceRule [φ] → UnpaidFabrication [φ]
def ParrFabricationDebt_adead : Prop := ∀ φ : PF, UncheckedInference [φ] → Debt φ ≠ EmptyDebt
def ParrFabricationDebt_adedd : Prop := ∀ φ : PF, OutOfContextClaim [φ] → ¬ CleanPaper [φ]
def ParrFabricationDebt_adeee : Prop := ∀ φ : PF, UnclosedInference [φ] → ¬ PaperGrounded [φ]
def ParrFabricationDebt_aeaaa : Prop := ∀ Δ : PF, HasFabrication [Δ] → Debt Δ ≠ EmptyDebt
def ParrFabricationDebt_aeaab : Prop := ∀ Δ : PF, HasFabrication [Δ] → ¬ CleanPaper [Δ]
def ParrFabricationDebt_aeaac : Prop := ∀ Δ : PF, HasFabrication [Δ] → UnpaidFabrication [Δ]
def ParrFabricationDebt_aeaad : Prop := ∀ Δ : PF, HasFabrication [Δ] → ¬ ValidDerivation [Δ]
def ParrFabricationDebt_aeaae : Prop := ∀ Δ : PF, HasFabrication [Δ] → ¬ PaperGrounded [Δ]
def ParrFabricationDebt_aeaba : Prop := ∀ Δ : PF, HasFabrication [Δ] → ¬ ClosedProof [Δ]
def ParrFabricationDebt_aeabb : Prop := ∀ Δ : PF, HasPalimpsestDebt [Δ] → Debt Δ ≠ EmptyDebt
def ParrFabricationDebt_aeabc : Prop := ∀ Δ : PF, HasPalimpsestDebt [Δ] → ¬ CleanPaper [Δ]
def ParrFabricationDebt_aeabd : Prop := ∀ Δ : PF, HasWeldClash [Δ] → Debt Δ ≠ EmptyDebt
def ParrFabricationDebt_aeabe : Prop := ∀ Δ : PF, HasWeldClash [Δ] → ¬ CleanPaper [Δ]
def ParrFabricationDebt_aeaca : Prop := ∀ Δ : PF, HasVacuousSeal [Δ] → Debt Δ ≠ EmptyDebt
def ParrFabricationDebt_aeacb : Prop := ∀ Δ : PF, HasVacuousSeal [Δ] → ¬ CleanPaper [Δ]
def ParrFabricationDebt_aeacc : Prop := ∀ Δ : PF, HasTwistDrift [Δ] → Debt Δ ≠ EmptyDebt
def ParrFabricationDebt_aeacd : Prop := ∀ Δ : PF, HasTwistDrift [Δ] → ¬ CleanPaper [Δ]
def ParrFabricationDebt_aeace : Prop := ∀ Δ : PF, HasFibreDebt [Δ] → Debt Δ ≠ EmptyDebt
def ParrFabricationDebt_aeada : Prop := ∀ Δ : PF, HasFibreDebt [Δ] → ¬ CleanPaper [Δ]
def ParrFabricationDebt_aeadb : Prop := ∀ Δ : PF, CleanPaper [Δ] → Debt Δ = EmptyDebt
def ParrFabricationDebt_aeadc : Prop := ∀ Δ : PF, CleanPaper [Δ] → ¬ HasFabrication [Δ]
def ParrFabricationDebt_aeadd : Prop := ∀ Δ : PF, CleanPaper [Δ] → ¬ HasPalimpsestDebt [Δ]
def ParrFabricationDebt_aeade : Prop := ∀ Δ : PF, CleanPaper [Δ] → ¬ HasWeldClash [Δ]
def ParrFabricationDebt_aeaea : Prop := ∀ Δ : PF, CleanPaper [Δ] → ¬ HasVacuousSeal [Δ]
def ParrFabricationDebt_aeaeb : Prop := ∀ Δ : PF, CleanPaper [Δ] → ¬ HasTwistDrift [Δ]
def ParrFabricationDebt_aeaec : Prop := ∀ Δ : PF, CleanPaper [Δ] → ¬ HasFibreDebt [Δ]
def ParrFabricationDebt_aeaed : Prop := ∀ Δ : PF, CleanPaper [Δ] → PaperGrounded [Δ]
def ParrFabricationDebt_aeaee : Prop := ∀ Δ : PF, CleanPaper [Δ] → ClosedProof [Δ]
def ParrFabricationDebt_aebaa : Prop := ∀ a b : PF, QuillWeld [a, b] → HasFabrication [a] → Debt (quillWeld a b) ≠ EmptyDebt
def ParrFabricationDebt_aebab : Prop := ∀ a b : PF, QuillWeld [a, b] → HasFabrication [b] → Debt (quillWeld a b) ≠ EmptyDebt
def ParrFabricationDebt_aebac : Prop := ∀ a b : PF, FibreJoin [a, b] → HasFabrication [a] → Debt (fibreJoin a b) ≠ EmptyDebt
def ParrFabricationDebt_aebad : Prop := ∀ a b : PF, FibreJoin [a, b] → HasFabrication [b] → Debt (fibreJoin a b) ≠ EmptyDebt
def ParrFabricationDebt_aebae : Prop := ∀ σ φ : PF, SealStep [σ, φ] → HasFabrication [φ] → Debt (sealStep σ φ) ≠ EmptyDebt
def ParrFabricationDebt_aebba : Prop := ∀ f g : PF, PalimpsestErasure [f, g] → HasFabrication [f] → Debt f ≠ EmptyDebt
def ParrFabricationDebt_aebbb : Prop := ∀ f g : PF, PalimpsestErasure [f, g] → HasFabrication [g] → Debt f ≠ EmptyDebt
def ParrFabricationDebt_aebbc : Prop := ∀ x : PF, ParchmentTwist [x] → HasFabrication [x] → Debt x ≠ EmptyDebt
def ParrFabricationDebt_aebbd : Prop := ∀ Δ : PF, ¬ HasFabrication [Δ] → ¬ HasPalimpsestDebt [Δ] → ¬ HasWeldClash [Δ] → ¬ HasVacuousSeal [Δ] → ¬ HasTwistDrift [Δ] → ¬ HasFibreDebt [Δ] → CleanPaper [Δ]
def ParrFabricationDebt_aebbe : Prop := ∀ Δ : PF, CleanPaper [Δ] → ValidDerivation [Δ]
def ParrFabricationDebt_aebca : Prop := ∀ f φ : PF, QuillStep [f, φ] → CleanPaper [(quillStep f φ)] → PaperGrounded [f, φ]
def ParrFabricationDebt_aebcb : Prop := ∀ f φ : PF, QuillStep [f, φ] → CleanPaper [(quillStep f φ)] → ¬ Fabricated [f, φ]
def ParrFabricationDebt_aebcc : Prop := ∀ f φ : PF, QuillStep [f, φ] → CleanPaper [(quillStep f φ)] → HasAntecedentFolio [f, φ]
def ParrFabricationDebt_aebcd : Prop := ∀ f φ : PF, QuillStep [f, φ] → CleanPaper [(quillStep f φ)] → ¬ GhostQuill [f, φ]
def ParrFabricationDebt_aebce : Prop := ∀ f φ : PF, QuillStep [f, φ] → CleanPaper [(quillStep f φ)] → ¬ ForgedCitation [f, φ]
def ParrFabricationDebt_aebda : Prop := ∀ f φ : PF, QuillStep [f, φ] → CleanPaper [(quillStep f φ)] → ¬ CircularFolioChain [f, φ]
def ParrFabricationDebt_aebdb : Prop := ∀ f φ : PF, QuillStep [f, φ] → CleanPaper [(quillStep f φ)] → ¬ OrphanTheorem [f, φ]
def ParrFabricationDebt_aebdc : Prop := ∀ f φ : PF, QuillStep [f, φ] → CleanPaper [(quillStep f φ)] → ¬ UninscribedPremise [f, φ]
def ParrFabricationDebt_aebdd : Prop := ∀ f φ : PF, QuillStep [f, φ] → CleanPaper [(quillStep f φ)] → ¬ PhantomLemma [f, φ]
def ParrFabricationDebt_aebde : Prop := ∀ f φ : PF, QuillStep [f, φ] → CleanPaper [(quillStep f φ)] → ¬ DetachedCorollary [f, φ]
def ParrFabricationDebt_aebea : Prop := ∀ f φ : PF, QuillStep [f, φ] → CleanPaper [(quillStep f φ)] → ¬ InventedScholium [f, φ]
def ParrFabricationDebt_aebeb : Prop := ∀ f φ : PF, QuillStep [f, φ] → CleanPaper [(quillStep f φ)] → ¬ SpuriousGloss [f, φ]
def ParrFabricationDebt_aebec : Prop := ∀ f φ : PF, QuillStep [f, φ] → CleanPaper [(quillStep f φ)] → ¬ BlankFolioAssertion [f, φ]
def ParrFabricationDebt_aebed : Prop := ∀ f φ : PF, QuillStep [f, φ] → CleanPaper [(quillStep f φ)] → ¬ FabricatedSource [f, φ]
def ParrFabricationDebt_aebee : Prop := ∀ f φ : PF, QuillStep [f, φ] → CleanPaper [(quillStep f φ)] → ¬ SeveredChain [f, φ]
def ParrFabricationDebt_aecaa : Prop := ∀ f φ : PF, QuillStep [f, φ] → CleanPaper [(quillStep f φ)] → ¬ UnlinkedAxiom [f, φ]
def ParrFabricationDebt_aecab : Prop := ∀ f φ : PF, QuillStep [f, φ] → CleanPaper [(quillStep f φ)] → ¬ FictiveProofStep [f, φ]
def ParrFabricationDebt_aecac : Prop := ∀ f φ : PF, QuillStep [f, φ] → CleanPaper [(quillStep f φ)] → ¬ HollowInference [f, φ]
def ParrFabricationDebt_aecad : Prop := ∀ f φ : PF, QuillStep [f, φ] → CleanPaper [(quillStep f φ)] → ¬ AbsentWitness [f, φ]
def ParrFabricationDebt_aecae : Prop := ∀ f φ : PF, QuillStep [f, φ] → CleanPaper [(quillStep f φ)] → ¬ BrokenFolioLink [f, φ]
def ParrFabricationDebt_aecba : Prop := ∀ f φ : PF, QuillStep [f, φ] → CleanPaper [(quillStep f φ)] → ¬ UnbackedClaim [f, φ]
def ParrFabricationDebt_aecbb : Prop := ∀ f φ : PF, QuillStep [f, φ] → CleanPaper [(quillStep f φ)] → ¬ FabricatedAttribution [f, φ]
def ParrFabricationDebt_aecbc : Prop := ∀ f φ : PF, QuillStep [f, φ] → CleanPaper [(quillStep f φ)] → ¬ MissingProofBody [f, φ]
def ParrFabricationDebt_aecbd : Prop := ∀ f φ : PF, QuillStep [f, φ] → CleanPaper [(quillStep f φ)] → ¬ SpeculativeFolio [f, φ]
def ParrFabricationDebt_aecbe : Prop := ∀ f φ : PF, QuillStep [f, φ] → CleanPaper [(quillStep f φ)] → ¬ UngroundedConclusion [f, φ]
def ParrFabricationDebt_aecca : Prop := ∀ f φ : PF, QuillStep [f, φ] → CleanPaper [(quillStep f φ)] → ¬ FabricatedDerivation [f, φ]
def ParrFabricationDebt_aeccb : Prop := ∀ f g φ : PF, PalimpsestErasure [f, g] → CleanPaper [f] → ¬ GhostTrace [f, g, φ]
def ParrFabricationDebt_aeccc : Prop := ∀ f g φ : PF, PalimpsestErasure [f, g] → CleanPaper [f] → ¬ UnattestedRemainder [f, g]
def ParrFabricationDebt_aeccd : Prop := ∀ c d : PF, QuillWeld [c, d] → CleanPaper [(quillWeld c d)] → ¬ Clash [c, d]
def ParrFabricationDebt_aecce : Prop := ∀ c d : PF, QuillWeld [c, d] → CleanPaper [(quillWeld c d)] → ¬ BrokenSeam [c, d]
def ParrFabricationDebt_aecda : Prop := ∀ σ φ : PF, SealStep [σ, φ] → CleanPaper [(sealStep σ φ)] → ¬ VacuousSeal [σ]
def ParrFabricationDebt_aecdb : Prop := ∀ σ φ : PF, SealStep [σ, φ] → CleanPaper [(sealStep σ φ)] → ¬ TrivialAssertion [φ]
def ParrFabricationDebt_aecdc : Prop := ∀ σ φ : PF, SealStep [σ, φ] → CleanPaper [(sealStep σ φ)] → ¬ ForgedSeal [σ]
def ParrFabricationDebt_aecdd : Prop := ∀ x : PF, ParchmentTwist [x] → CleanPaper [x] → ¬ InvertedAttribution [x]
def ParrFabricationDebt_aecde : Prop := ∀ x : PF, ParchmentTwist [x] → CleanPaper [x] → ¬ MisattributedClaim [x]
def ParrFabricationDebt_aecea : Prop := ∀ a b : PF, MarginaliaFibre [a, b] → CleanPaper [(fibreJoin a b)] → CleanPaper [a]
def ParrFabricationDebt_aeceb : Prop := ∀ a b : PF, MarginaliaFibre [a, b] → CleanPaper [(fibreJoin a b)] → CleanPaper [b]
def ParrFabricationDebt_aecec : Prop := ∀ a b : PF, MarginaliaFibre [a, b] → CleanPaper [(fibreJoin a b)] → ¬ UnanchoredGloss [a, b]
def ParrFabricationDebt_aeced : Prop := ∀ a b : PF, MarginaliaFibre [a, b] → CleanPaper [(fibreJoin a b)] → ¬ FloatingScholium [a, b]
def ParrFabricationDebt_aecee : Prop := ∀ a b : PF, MarginaliaFibre [a, b] → CleanPaper [(fibreJoin a b)] → ¬ DisconnectedNote [a, b]
def ParrFabricationDebt_aedaa : Prop := ∀ φ : PF, UnprovedConjecture [φ] → ¬ CleanPaper [φ]
def ParrFabricationDebt_aedab : Prop := ∀ φ : PF, VacuousStatement [φ] → ¬ CleanPaper [φ]
def ParrFabricationDebt_aedac : Prop := ∀ φ : PF, OverclaimedTheorem [φ] → ¬ CleanPaper [φ]
def ParrFabricationDebt_aedad : Prop := ∀ φ : PF, UnformalizedDefinition [φ] → ¬ CleanPaper [φ]
def ParrFabricationDebt_aedae : Prop := ∀ φ : PF, MissingQuantifierBound [φ] → ¬ CleanPaper [φ]
def ParrFabricationDebt_aedba : Prop := ∀ φ : PF, UncheckedHypothesis [φ] → ¬ CleanPaper [φ]
def ParrFabricationDebt_aedbb : Prop := ∀ φ : PF, PlaceholderProof [φ] → ¬ CleanPaper [φ]
def ParrFabricationDebt_aedbc : Prop := ∀ φ : PF, StubTheorem [φ] → ¬ CleanPaper [φ]
def ParrFabricationDebt_aedbd : Prop := ∀ φ : PF, HandWavedStep [φ] → ¬ CleanPaper [φ]
def ParrFabricationDebt_aedbe : Prop := ∀ φ : PF, InformalLeap [φ] → ¬ CleanPaper [φ]
def ParrFabricationDebt_aedca : Prop := ∀ φ : PF, AttestedWithoutProof [φ] → ¬ CleanPaper [φ]
def ParrFabricationDebt_aedcb : Prop := ∀ φ : PF, ClaimedClosedWithoutKernel [φ] → ¬ CleanPaper [φ]
def ParrFabricationDebt_aedcc : Prop := ∀ φ : PF, PrematureClosure [φ] → ¬ CleanPaper [φ]
def ParrFabricationDebt_aedcd : Prop := ∀ φ : PF, FalseClosure [φ] → ¬ CleanPaper [φ]
def ParrFabricationDebt_aedce : Prop := ∀ φ : PF, CosmeticClosure [φ] → ¬ CleanPaper [φ]
def ParrFabricationDebt_aedda : Prop := ∀ φ : PF, SummaryDrift [φ] → ¬ CleanPaper [φ]
def ParrFabricationDebt_aeddb : Prop := ∀ φ : PF, AbstractOverclaim [φ] → ¬ CleanPaper [φ]
def ParrFabricationDebt_aeddc : Prop := ∀ φ : PF, IntroductionInflation [φ] → ¬ CleanPaper [φ]
def ParrFabricationDebt_aeddd : Prop := ∀ φ : PF, ConclusionBluff [φ] → ¬ CleanPaper [φ]
def ParrFabricationDebt_aedde : Prop := ∀ φ : PF, UnbackedSummary [φ] → ¬ CleanPaper [φ]
def ParrFabricationDebt_aedea : Prop := ∀ φ : PF, FabricatedCitation [φ] → ¬ CleanPaper [φ]
def ParrFabricationDebt_aedeb : Prop := ∀ φ : PF, MissingCitation [φ] → ¬ CleanPaper [φ]
def ParrFabricationDebt_aedec : Prop := ∀ φ : PF, MisquotedClaim [φ] → ¬ CleanPaper [φ]
def ParrFabricationDebt_aeeee : Prop := ∀ φ : PF, DistortedQuote [φ] → ¬ CleanPaper [φ]

end ParrFolio