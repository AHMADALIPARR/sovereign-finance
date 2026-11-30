-- Parr-Folio Algebra (PF): a number-free proof-debt calculus.
--
-- STATUS: OPEN PROOF DEBT. Every ParrFabricationDebt_* below is a `def`
-- (a Prop statement), NOT a proved theorem. None of them is discharged.
-- A lemma is discharged only by a kernel-checked proof establishing
-- CleanPaper for the corresponding folio derivation. An `axiom` here
-- introduces the PF vocabulary only; it proves nothing.
--
-- This file is the clean five-hundred: the first 500 lexicographic
-- five-letter words over {a, b, c, d, e} (aaaaa through adeee), in the
-- five blocks of the PF specification. It shares the algebra vocabulary
-- with hkdsl/ParrFolio.lean (the four-hundred-seventy doc-faithful
-- statements); the two files are one system, not two.
--
-- Disambiguation: QuillStep / QuillWeld / FibreJoin / SealStep name
-- relations (List PF -> Prop) in hypothesis position, and the lowercase
-- quillStep / quillWeld / fibreJoin / sealStep name the PF-valued
-- operations inside Debt (...) and CleanPaper (...).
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

def ParrFabricationDebt_aaaac : Prop := ∀ f φ : PF, HasAntecedentFolio [f, φ] → ¬ PaperGrounded [f, φ]

def ParrFabricationDebt_aaaad : Prop := ∀ f φ : PF, ForgedCitation [f, φ] → ¬ ClosedProof [f, φ]

def ParrFabricationDebt_aaaae : Prop := ∀ f φ : PF, CircularFolioChain [f, φ] → ¬ ValidDerivation [f, φ]

def ParrFabricationDebt_aaaba : Prop := ∀ f g φ : PF, PalimpsestErasure [f, g] → GhostTrace [f, g, φ] → Debt (quillStep f φ) ≠ EmptyDebt

def ParrFabricationDebt_aaabb : Prop := ∀ f g φ : PF, ScrapedInk [f, g] → ¬ PaperGrounded [f, φ]

def ParrFabricationDebt_aaabc : Prop := ∀ f g φ : PF, OverwrittenFolio [f, g] → UnpaidFabrication [f, φ]

def ParrFabricationDebt_aaabd : Prop := ∀ c d : PF, QuillWeld [c, d] → Clash [c, d] → Debt (quillWeld c d) ≠ EmptyDebt

def ParrFabricationDebt_aaabe : Prop := ∀ c d φ : PF, BrokenSeam [c, d] → ¬ ValidDerivation [φ]

def ParrFabricationDebt_aaaca : Prop := ∀ c d φ : PF, UnalignedQuill [c, d] → UnpaidFabrication [φ]

def ParrFabricationDebt_aaacb : Prop := ∀ c d φ : PF, SkewedFolioWeld [c, d] → ¬ PaperGrounded [φ]

def ParrFabricationDebt_aaacc : Prop := ∀ σ φ : PF, VacuousSeal [σ] → Asserts [σ, φ] → Debt (sealStep σ φ) ≠ EmptyDebt

def ParrFabricationDebt_aaacd : Prop := ∀ σ φ : PF, ForgedSeal [σ] → ¬ PaperGrounded [φ]

def ParrFabricationDebt_aaace : Prop := ∀ σ φ : PF, UnverifiedStamp [σ] → UnpaidFabrication [φ]

def ParrFabricationDebt_aaada : Prop := ∀ x : PF, InvertedAttribution [x] → Debt x ≠ EmptyDebt

def ParrFabricationDebt_aaadb : Prop := ∀ x : PF, MisattributedClaim [x] → ¬ PaperGrounded [x]

def ParrFabricationDebt_aaadc : Prop := ∀ x : PF, SwappedAuthorship [x] → UnpaidFabrication [x]

def ParrFabricationDebt_aaadd : Prop := ∀ f φ : PF, OrphanTheorem [f, φ] → Debt (quillStep f φ) ≠ EmptyDebt

def ParrFabricationDebt_aaade : Prop := ∀ f φ : PF, ¬ HasAntecedentFolio [f, φ] → UnpaidFabrication [f, φ]

def ParrFabricationDebt_aaaea : Prop := ∀ f φ : PF, PhantomLemma [f, φ] → ¬ PaperGrounded [f, φ]

def ParrFabricationDebt_aaaeb : Prop := ∀ f φ : PF, DetachedCorollary [f, φ] → ¬ ClosedProof [f, φ]

def ParrFabricationDebt_aaaec : Prop := ∀ f φ : PF, InventedScholium [f, φ] → ¬ ValidDerivation [f, φ]

def ParrFabricationDebt_aaaed : Prop := ∀ f g φ : PF, ErasedPremise [f, g] → GhostTrace [f, g, φ] → Debt (quillStep f φ) ≠ EmptyDebt

def ParrFabricationDebt_aaaee : Prop := ∀ f g φ : PF, UnrepairedPalimpsest [f, g] → ¬ PaperGrounded [f, φ]

def ParrFabricationDebt_aabaa : Prop := ∀ f g φ : PF, HiddenErasure [f, g] → UnpaidFabrication [f, φ]

def ParrFabricationDebt_aabab : Prop := ∀ c d : PF, QuillWeld [c, d] → DisjointMargin [c, d] → Debt (quillWeld c d) ≠ EmptyDebt

def ParrFabricationDebt_aabac : Prop := ∀ c d φ : PF, PrematureWeld [c, d] → ¬ ValidDerivation [φ]

def ParrFabricationDebt_aabad : Prop := ∀ c d φ : PF, UnprovedBridge [c, d] → UnpaidFabrication [φ]

def ParrFabricationDebt_aabae : Prop := ∀ c d φ : PF, FalseSeam [c, d] → ¬ PaperGrounded [φ]

def ParrFabricationDebt_aabba : Prop := ∀ σ φ : PF, DetachedSeal [σ] → Asserts [σ, φ] → Debt (sealStep σ φ) ≠ EmptyDebt

def ParrFabricationDebt_aabbb : Prop := ∀ σ φ : PF, PrematureSeal [σ] → ¬ PaperGrounded [φ]

def ParrFabricationDebt_aabbc : Prop := ∀ σ φ : PF, CosmeticSeal [σ] → UnpaidFabrication [φ]

def ParrFabricationDebt_aabbd : Prop := ∀ x : PF, TwistedPremise [x] → Debt x ≠ EmptyDebt

def ParrFabricationDebt_aabbe : Prop := ∀ x : PF, FlippedConverse [x] → ¬ PaperGrounded [x]

def ParrFabricationDebt_aabca : Prop := ∀ x : PF, UnverifiedTwist [x] → UnpaidFabrication [x]

def ParrFabricationDebt_aabcb : Prop := ∀ f φ : PF, SpuriousGloss [f, φ] → Debt (quillStep f φ) ≠ EmptyDebt

def ParrFabricationDebt_aabcc : Prop := ∀ f φ : PF, ¬ HasAntecedentFolio [f, φ] → UnpaidFabrication [f, φ]

def ParrFabricationDebt_aabcd : Prop := ∀ f φ : PF, FabricatedSource [f, φ] → ¬ PaperGrounded [f, φ]

def ParrFabricationDebt_aabce : Prop := ∀ f φ : PF, SeveredChain [f, φ] → ¬ ClosedProof [f, φ]

def ParrFabricationDebt_aabda : Prop := ∀ f φ : PF, UnlinkedAxiom [f, φ] → ¬ ValidDerivation [f, φ]

def ParrFabricationDebt_aabdb : Prop := ∀ f g φ : PF, MaskedCorrection [f, g] → GhostTrace [f, g, φ] → Debt (quillStep f φ) ≠ EmptyDebt

def ParrFabricationDebt_aabdc : Prop := ∀ f g φ : PF, StrippedJustification [f, g] → ¬ PaperGrounded [f, φ]

def ParrFabricationDebt_aabdd : Prop := ∀ f g φ : PF, SuppressedCounterexample [f, g] → UnpaidFabrication [f, φ]

def ParrFabricationDebt_aabde : Prop := ∀ c d : PF, QuillWeld [c, d] → ContradictoryFolio [c, d] → Debt (quillWeld c d) ≠ EmptyDebt

def ParrFabricationDebt_aabea : Prop := ∀ c d φ : PF, HollowWeld [c, d] → ¬ ValidDerivation [φ]

def ParrFabricationDebt_aabeb : Prop := ∀ c d φ : PF, SyntheticJoin [c, d] → UnpaidFabrication [φ]

def ParrFabricationDebt_aabec : Prop := ∀ c d φ : PF, UnverifiedGlue [c, d] → ¬ PaperGrounded [φ]

def ParrFabricationDebt_aabed : Prop := ∀ σ φ : PF, HollowSeal [σ] → Asserts [σ, φ] → Debt (sealStep σ φ) ≠ EmptyDebt

def ParrFabricationDebt_aabee : Prop := ∀ σ φ : PF, UncheckedStamp [σ] → ¬ PaperGrounded [φ]

def ParrFabricationDebt_aacaa : Prop := ∀ σ φ : PF, PhantomSeal [σ] → UnpaidFabrication [φ]

def ParrFabricationDebt_aacab : Prop := ∀ x : PF, SpeciousConverse [x] → Debt x ≠ EmptyDebt

def ParrFabricationDebt_aacac : Prop := ∀ x : PF, ReversedFolio [x] → ¬ PaperGrounded [x]

def ParrFabricationDebt_aacad : Prop := ∀ x : PF, DistortedProvenance [x] → UnpaidFabrication [x]

def ParrFabricationDebt_aacae : Prop := ∀ f φ : PF, FictiveProofStep [f, φ] → Debt (quillStep f φ) ≠ EmptyDebt

def ParrFabricationDebt_aacba : Prop := ∀ f φ : PF, ¬ HasAntecedentFolio [f, φ] → UnpaidFabrication [f, φ]

def ParrFabricationDebt_aacbb : Prop := ∀ f φ : PF, AbsentWitness [f, φ] → ¬ PaperGrounded [f, φ]

def ParrFabricationDebt_aacbc : Prop := ∀ f φ : PF, BrokenFolioLink [f, φ] → ¬ ClosedProof [f, φ]

def ParrFabricationDebt_aacbd : Prop := ∀ f φ : PF, UnbackedClaim [f, φ] → ¬ ValidDerivation [f, φ]

def ParrFabricationDebt_aacbe : Prop := ∀ f g φ : PF, DeletedHypothesis [f, g] → GhostTrace [f, g, φ] → Debt (quillStep f φ) ≠ EmptyDebt

def ParrFabricationDebt_aacca : Prop := ∀ f g φ : PF, OmittedStep [f, g] → ¬ PaperGrounded [f, φ]

def ParrFabricationDebt_aaccb : Prop := ∀ f g φ : PF, TruncatedProof [f, g] → UnpaidFabrication [f, φ]

def ParrFabricationDebt_aaccc : Prop := ∀ c d : PF, QuillWeld [c, d] → ForcedFolioJoin [c, d] → Debt (quillWeld c d) ≠ EmptyDebt

def ParrFabricationDebt_aaccd : Prop := ∀ c d φ : PF, MismatchedCarrier [c, d] → ¬ ValidDerivation [φ]

def ParrFabricationDebt_aacce : Prop := ∀ c d φ : PF, UncheckedComposition [c, d] → UnpaidFabrication [φ]

def ParrFabricationDebt_aacda : Prop := ∀ c d φ : PF, PhantomWeld [c, d] → ¬ PaperGrounded [φ]

def ParrFabricationDebt_aacdb : Prop := ∀ σ φ : PF, StaleSeal [σ] → Asserts [σ, φ] → Debt (sealStep σ φ) ≠ EmptyDebt

def ParrFabricationDebt_aacdc : Prop := ∀ σ φ : PF, OverclaimedSeal [σ] → ¬ PaperGrounded [φ]

def ParrFabricationDebt_aacdd : Prop := ∀ σ φ : PF, BrokenWax [σ] → UnpaidFabrication [φ]

def ParrFabricationDebt_aacde : Prop := ∀ x : PF, UncheckedTwist [x] → Debt x ≠ EmptyDebt

def ParrFabricationDebt_aacea : Prop := ∀ x : PF, FalseProvenance [x] → ¬ PaperGrounded [x]

def ParrFabricationDebt_aaceb : Prop := ∀ x : PF, HollowAttribution [x] → UnpaidFabrication [x]

def ParrFabricationDebt_aacec : Prop := ∀ f φ : PF, FabricatedAttribution [f, φ] → Debt (quillStep f φ) ≠ EmptyDebt

def ParrFabricationDebt_aaced : Prop := ∀ f φ : PF, ¬ HasAntecedentFolio [f, φ] → UnpaidFabrication [f, φ]

def ParrFabricationDebt_aacee : Prop := ∀ f φ : PF, SpeculativeFolio [f, φ] → ¬ PaperGrounded [f, φ]

def ParrFabricationDebt_aadaa : Prop := ∀ f φ : PF, UngroundedConclusion [f, φ] → ¬ ClosedProof [f, φ]

def ParrFabricationDebt_aadab : Prop := ∀ f φ : PF, FabricatedDerivation [f, φ] → ¬ ValidDerivation [f, φ]

def ParrFabricationDebt_aadac : Prop := ∀ f g φ : PF, ClippedDerivation [f, g] → GhostTrace [f, g, φ] → Debt (quillStep f φ) ≠ EmptyDebt

def ParrFabricationDebt_aadad : Prop := ∀ f g φ : PF, SilentRevision [f, g] → ¬ PaperGrounded [f, φ]

def ParrFabricationDebt_aadae : Prop := ∀ f g φ : PF, UnrecordedEdit [f, g] → UnpaidFabrication [f, φ]

def ParrFabricationDebt_aadba : Prop := ∀ c d : PF, QuillWeld [c, d] → UnanchoredLink [c, d] → Debt (quillWeld c d) ≠ EmptyDebt

def ParrFabricationDebt_aadbb : Prop := ∀ c d φ : PF, DriftFolioJoin [c, d] → ¬ ValidDerivation [φ]

def ParrFabricationDebt_aadbc : Prop := ∀ c d φ : PF, FracturedChain [c, d] → UnpaidFabrication [φ]

def ParrFabricationDebt_aadbd : Prop := ∀ c d φ : PF, UnsettledGlue [c, d] → ¬ PaperGrounded [φ]

def ParrFabricationDebt_aadbe : Prop := ∀ σ φ : PF, UnprovenSeal [σ] → Asserts [σ, φ] → Debt (sealStep σ φ) ≠ EmptyDebt

def ParrFabricationDebt_aadca : Prop := ∀ σ φ : PF, ReusedSeal [σ] → ¬ PaperGrounded [φ]

def ParrFabricationDebt_aadcb : Prop := ∀ σ φ : PF, UnanchoredSeal [σ] → UnpaidFabrication [φ]

def ParrFabricationDebt_aadcc : Prop := ∀ x : PF, GhostAuthor [x] → Debt x ≠ EmptyDebt

def ParrFabricationDebt_aadcd : Prop := ∀ x : PF, DisplacedClaim [x] → ¬ PaperGrounded [x]

def ParrFabricationDebt_aadce : Prop := ∀ x : PF, UnprovedConverse [x] → UnpaidFabrication [x]

def ParrFabricationDebt_aadda : Prop := ∀ f φ : PF, Fabricated [f, φ] → Debt (quillStep f φ) ≠ EmptyDebt

def ParrFabricationDebt_aaddb : Prop := ∀ f φ : PF, ¬ HasAntecedentFolio [f, φ] → UnpaidFabrication [f, φ]

def ParrFabricationDebt_aaddc : Prop := ∀ f φ : PF, HasAntecedentFolio [f, φ] → ¬ PaperGrounded [f, φ]

def ParrFabricationDebt_aaddd : Prop := ∀ f φ : PF, ForgedCitation [f, φ] → ¬ ClosedProof [f, φ]

def ParrFabricationDebt_aadde : Prop := ∀ f φ : PF, CircularFolioChain [f, φ] → ¬ ValidDerivation [f, φ]

def ParrFabricationDebt_aadea : Prop := ∀ f g φ : PF, BlurredQuill [f, g] → GhostTrace [f, g, φ] → Debt (quillStep f φ) ≠ EmptyDebt

def ParrFabricationDebt_aadeb : Prop := ∀ f g φ : PF, FadedInscription [f, g] → ¬ PaperGrounded [f, φ]

def ParrFabricationDebt_aadec : Prop := ∀ f g φ : PF, IllegibleBridge [f, g] → UnpaidFabrication [f, φ]

def ParrFabricationDebt_aaded : Prop := ∀ c d : PF, QuillWeld [c, d] → LooseFolioSeam [c, d] → Debt (quillWeld c d) ≠ EmptyDebt

def ParrFabricationDebt_aadee : Prop := ∀ c d φ : PF, UngroundedBridge [c, d] → ¬ ValidDerivation [φ]

def ParrFabricationDebt_aaeaa : Prop := ∀ x : PF, FabricatedOrigin [x] → Debt x ≠ EmptyDebt

def ParrFabricationDebt_aaeab : Prop := ∀ x : PF, SkewedAttribution [x] → ¬ ClosedProof [x]

def ParrFabricationDebt_aaeac : Prop := ∀ x : PF, PhantomOrigin [x] → UnpaidFabrication [x]

def ParrFabricationDebt_aaead : Prop := ∀ x : PF, UngroundedTwist [x] → ¬ ValidDerivation [x]

def ParrFabricationDebt_aaeae : Prop := ∀ a b : PF, MarginaliaFibre [a, b] → HasDebt [a] → Debt (fibreJoin a b) ≠ EmptyDebt

def ParrFabricationDebt_aaeba : Prop := ∀ a b : PF, UnanchoredGloss [a, b] → HasDebt [b] → Debt (fibreJoin a b) ≠ EmptyDebt

def ParrFabricationDebt_aaebb : Prop := ∀ a b : PF, FloatingScholium [a, b] → ¬ PaperGrounded [a]

def ParrFabricationDebt_aaebc : Prop := ∀ a b : PF, DisconnectedNote [a, b] → UnpaidFabrication [b]

def ParrFabricationDebt_aaebd : Prop := ∀ a b : PF, ExtraneousGloss [a, b] → ¬ ClosedProof [a]

def ParrFabricationDebt_aaebe : Prop := ∀ f g : PF, BleachedFolio [f, g] → ¬ ValidDerivation [f]

def ParrFabricationDebt_aaeca : Prop := ∀ f g : PF, RedactedLemma [f, g] → Debt f ≠ EmptyDebt

def ParrFabricationDebt_aaecb : Prop := ∀ f g : PF, SmudgedProof [f, g] → UnpaidFabrication [g]

def ParrFabricationDebt_aaecc : Prop := ∀ f g : PF, ScorchedMargin [f, g] → ¬ ClosedProof [f]

def ParrFabricationDebt_aaecd : Prop := ∀ f g : PF, TornFolio [f, g] → ¬ PaperGrounded [g]

def ParrFabricationDebt_aaece : Prop := ∀ x : PF, SeveredProvenance [x] → Debt x ≠ EmptyDebt

def ParrFabricationDebt_aaeda : Prop := ∀ x : PF, UnclosedTwist [x] → ¬ ClosedProof [x]

def ParrFabricationDebt_aaedb : Prop := ∀ x : PF, BorrowedClaim [x] → UnpaidFabrication [x]

def ParrFabricationDebt_aaedc : Prop := ∀ x : PF, UnverifiedAuthorship [x] → ¬ ValidDerivation [x]

def ParrFabricationDebt_aaedd : Prop := ∀ a b : PF, UnprovedGloss [a, b] → HasDebt [a] → Debt (fibreJoin a b) ≠ EmptyDebt

def ParrFabricationDebt_aaede : Prop := ∀ a b : PF, CircularGloss [a, b] → HasDebt [b] → Debt (fibreJoin a b) ≠ EmptyDebt

def ParrFabricationDebt_aaeea : Prop := ∀ a b : PF, FabricatedNote [a, b] → ¬ PaperGrounded [a]

def ParrFabricationDebt_aaeeb : Prop := ∀ a b : PF, LooseGloss [a, b] → UnpaidFabrication [b]

def ParrFabricationDebt_aaeec : Prop := ∀ a b : PF, OrphanGloss [a, b] → ¬ ClosedProof [a]

def ParrFabricationDebt_aaeed : Prop := ∀ f g : PF, SeveredMargin [f, g] → ¬ ValidDerivation [f]

def ParrFabricationDebt_aaeee : Prop := ∀ f g : PF, UnhealedPalimpsest [f, g] → Debt f ≠ EmptyDebt

def ParrFabricationDebt_abaaa : Prop := ∀ f g : PF, OutOfOrderFolio [f, g] → UnpaidFabrication [g]

def ParrFabricationDebt_abaab : Prop := ∀ f g : PF, RetroactiveFolio [f, g] → ¬ ClosedProof [f]

def ParrFabricationDebt_abaac : Prop := ∀ f g : PF, BackdatedClaim [f, g] → ¬ PaperGrounded [g]

def ParrFabricationDebt_abaad : Prop := ∀ x : PF, SpoofedOrigin [x] → Debt x ≠ EmptyDebt

def ParrFabricationDebt_abaae : Prop := ∀ x : PF, UnprovedOrigin [x] → ¬ ClosedProof [x]

def ParrFabricationDebt_ababa : Prop := ∀ x : PF, ParchmentTwist [x] → UnpaidFabrication [x]

def ParrFabricationDebt_ababb : Prop := ∀ x : PF, InvertedAttribution [x] → ¬ ValidDerivation [x]

def ParrFabricationDebt_ababc : Prop := ∀ a b : PF, UngroundedNote [a, b] → HasDebt [a] → Debt (fibreJoin a b) ≠ EmptyDebt

def ParrFabricationDebt_ababd : Prop := ∀ a b : PF, BlankGloss [a, b] → HasDebt [b] → Debt (fibreJoin a b) ≠ EmptyDebt

def ParrFabricationDebt_ababe : Prop := ∀ a b : PF, SpuriousNote [a, b] → ¬ PaperGrounded [a]

def ParrFabricationDebt_abaca : Prop := ∀ a b : PF, BrokenGloss [a, b] → UnpaidFabrication [b]

def ParrFabricationDebt_abacb : Prop := ∀ a b : PF, UncheckedNote [a, b] → ¬ ClosedProof [a]

def ParrFabricationDebt_abacc : Prop := ∀ f g : PF, AnachronisticFolio [f, g] → ¬ ValidDerivation [f]

def ParrFabricationDebt_abacd : Prop := ∀ f g : PF, PrematureConclusion [f, g] → Debt f ≠ EmptyDebt

def ParrFabricationDebt_abace : Prop := ∀ f g : PF, UnorderedPremise [f, g] → UnpaidFabrication [g]

def ParrFabricationDebt_abada : Prop := ∀ f g : PF, InvertedSequence [f, g] → ¬ ClosedProof [f]

def ParrFabricationDebt_abadb : Prop := ∀ f g : PF, ShiftedFolio [f, g] → ¬ PaperGrounded [g]

def ParrFabricationDebt_abadc : Prop := ∀ x : PF, MisattributedClaim [x] → Debt x ≠ EmptyDebt

def ParrFabricationDebt_abadd : Prop := ∀ x : PF, SwappedAuthorship [x] → ¬ ClosedProof [x]

def ParrFabricationDebt_abade : Prop := ∀ x : PF, TwistedPremise [x] → UnpaidFabrication [x]

def ParrFabricationDebt_abaea : Prop := ∀ x : PF, FlippedConverse [x] → ¬ ValidDerivation [x]

def ParrFabricationDebt_abaeb : Prop := ∀ a b : PF, PhantomGloss [a, b] → HasDebt [a] → Debt (fibreJoin a b) ≠ EmptyDebt

def ParrFabricationDebt_abaec : Prop := ∀ a b : PF, HollowNote [a, b] → HasDebt [b] → Debt (fibreJoin a b) ≠ EmptyDebt

def ParrFabricationDebt_abaed : Prop := ∀ a b : PF, DetachedGloss [a, b] → ¬ PaperGrounded [a]

def ParrFabricationDebt_abaee : Prop := ∀ a b : PF, UnverifiedGloss [a, b] → UnpaidFabrication [b]

def ParrFabricationDebt_abbaa : Prop := ∀ a b : PF, SkewedGloss [a, b] → ¬ ClosedProof [a]

def ParrFabricationDebt_abbab : Prop := ∀ f g : PF, DisplacedFolio [f, g] → ¬ ValidDerivation [f]

def ParrFabricationDebt_abbac : Prop := ∀ f g : PF, JumpedStep [f, g] → Debt f ≠ EmptyDebt

def ParrFabricationDebt_abbad : Prop := ∀ f g : PF, SkippedLemma [f, g] → UnpaidFabrication [g]

def ParrFabricationDebt_abbae : Prop := ∀ f g : PF, HoppedPremise [f, g] → ¬ ClosedProof [f]

def ParrFabricationDebt_abbba : Prop := ∀ f g : PF, LeapedProof [f, g] → ¬ PaperGrounded [g]

def ParrFabricationDebt_abbbb : Prop := ∀ x : PF, UnverifiedTwist [x] → Debt x ≠ EmptyDebt

def ParrFabricationDebt_abbbc : Prop := ∀ x : PF, SpeciousConverse [x] → ¬ ClosedProof [x]

def ParrFabricationDebt_abbbd : Prop := ∀ x : PF, ReversedFolio [x] → UnpaidFabrication [x]

def ParrFabricationDebt_abbbe : Prop := ∀ x : PF, DistortedProvenance [x] → ¬ ValidDerivation [x]

def ParrFabricationDebt_abbca : Prop := ∀ a b : PF, FictiveGloss [a, b] → HasDebt [a] → Debt (fibreJoin a b) ≠ EmptyDebt

def ParrFabricationDebt_abbcb : Prop := ∀ a b : PF, DriftGloss [a, b] → HasDebt [b] → Debt (fibreJoin a b) ≠ EmptyDebt

def ParrFabricationDebt_abbcc : Prop := ∀ a b : PF, VoidGloss [a, b] → ¬ PaperGrounded [a]

def ParrFabricationDebt_abbcd : Prop := ∀ a b : PF, UnclosedGloss [a, b] → UnpaidFabrication [b]

def ParrFabricationDebt_abbce : Prop := ∀ a b : PF, MarginaliaFibre [a, b] → ¬ ClosedProof [a]

def ParrFabricationDebt_abbda : Prop := ∀ f g : PF, TransposedFolio [f, g] → ¬ ValidDerivation [f]

def ParrFabricationDebt_abbdb : Prop := ∀ f g : PF, ScrambledOrder [f, g] → Debt f ≠ EmptyDebt

def ParrFabricationDebt_abbdc : Prop := ∀ f g : PF, UnprovenOrder [f, g] → UnpaidFabrication [g]

def ParrFabricationDebt_abbdd : Prop := ∀ f g : PF, FabricatedOrder [f, g] → ¬ ClosedProof [f]

def ParrFabricationDebt_abbde : Prop := ∀ f g : PF, SpeciousOrder [f, g] → ¬ PaperGrounded [g]

def ParrFabricationDebt_abbea : Prop := ∀ x : PF, UncheckedTwist [x] → Debt x ≠ EmptyDebt

def ParrFabricationDebt_abbeb : Prop := ∀ x : PF, FalseProvenance [x] → ¬ ClosedProof [x]

def ParrFabricationDebt_abbec : Prop := ∀ x : PF, HollowAttribution [x] → UnpaidFabrication [x]

def ParrFabricationDebt_abbed : Prop := ∀ x : PF, GhostAuthor [x] → ¬ ValidDerivation [x]

def ParrFabricationDebt_abbee : Prop := ∀ a b : PF, UnanchoredGloss [a, b] → HasDebt [a] → Debt (fibreJoin a b) ≠ EmptyDebt

def ParrFabricationDebt_abcaa : Prop := ∀ a b : PF, FloatingScholium [a, b] → HasDebt [b] → Debt (fibreJoin a b) ≠ EmptyDebt

def ParrFabricationDebt_abcab : Prop := ∀ a b : PF, DisconnectedNote [a, b] → ¬ PaperGrounded [a]

def ParrFabricationDebt_abcac : Prop := ∀ a b : PF, ExtraneousGloss [a, b] → UnpaidFabrication [b]

def ParrFabricationDebt_abcad : Prop := ∀ a b : PF, UnprovedGloss [a, b] → ¬ ClosedProof [a]

def ParrFabricationDebt_abcae : Prop := ∀ f g : PF, UngroundedOrder [f, g] → ¬ ValidDerivation [f]

def ParrFabricationDebt_abcba : Prop := ∀ f g : PF, UnclosedOrder [f, g] → Debt f ≠ EmptyDebt

def ParrFabricationDebt_abcbb : Prop := ∀ f g : PF, PalimpsestErasure [f, g] → UnpaidFabrication [g]

def ParrFabricationDebt_abcbc : Prop := ∀ f g : PF, ScrapedInk [f, g] → ¬ ClosedProof [f]

def ParrFabricationDebt_abcbd : Prop := ∀ f g : PF, OverwrittenFolio [f, g] → ¬ PaperGrounded [g]

def ParrFabricationDebt_abcbe : Prop := ∀ x : PF, DisplacedClaim [x] → Debt x ≠ EmptyDebt

def ParrFabricationDebt_abcca : Prop := ∀ x : PF, UnprovedConverse [x] → ¬ ClosedProof [x]

def ParrFabricationDebt_abccb : Prop := ∀ x : PF, FabricatedOrigin [x] → UnpaidFabrication [x]

def ParrFabricationDebt_abccc : Prop := ∀ x : PF, SkewedAttribution [x] → ¬ ValidDerivation [x]

def ParrFabricationDebt_abccd : Prop := ∀ a b : PF, CircularGloss [a, b] → HasDebt [a] → Debt (fibreJoin a b) ≠ EmptyDebt

def ParrFabricationDebt_abcce : Prop := ∀ a b : PF, FabricatedNote [a, b] → HasDebt [b] → Debt (fibreJoin a b) ≠ EmptyDebt

def ParrFabricationDebt_abcda : Prop := ∀ a b : PF, LooseGloss [a, b] → ¬ PaperGrounded [a]

def ParrFabricationDebt_abcdb : Prop := ∀ a b : PF, OrphanGloss [a, b] → UnpaidFabrication [b]

def ParrFabricationDebt_abcdc : Prop := ∀ a b : PF, UngroundedNote [a, b] → ¬ ClosedProof [a]

def ParrFabricationDebt_abcdd : Prop := ∀ f g : PF, ErasedPremise [f, g] → ¬ ValidDerivation [f]

def ParrFabricationDebt_abcde : Prop := ∀ f g : PF, UnrepairedPalimpsest [f, g] → Debt f ≠ EmptyDebt

def ParrFabricationDebt_abcea : Prop := ∀ f g : PF, HiddenErasure [f, g] → UnpaidFabrication [g]

def ParrFabricationDebt_abceb : Prop := ∀ f g : PF, MaskedCorrection [f, g] → ¬ ClosedProof [f]

def ParrFabricationDebt_abcec : Prop := ∀ f g : PF, StrippedJustification [f, g] → ¬ PaperGrounded [g]

def ParrFabricationDebt_abced : Prop := ∀ x : PF, PhantomOrigin [x] → Debt x ≠ EmptyDebt

def ParrFabricationDebt_abcee : Prop := ∀ x : PF, UngroundedTwist [x] → ¬ ClosedProof [x]

def ParrFabricationDebt_abdaa : Prop := ∀ φ : PF, TrivialAssertion [φ] → Debt φ ≠ EmptyDebt

def ParrFabricationDebt_abdab : Prop := ∀ φ : PF, TautologicalClaim [φ] → ¬ GenuineProof [φ]

def ParrFabricationDebt_abdac : Prop := ∀ φ : PF, UnprovedConjecture [φ] → UnpaidFabrication [φ]

def ParrFabricationDebt_abdad : Prop := ∀ φ : PF, VacuousStatement [φ] → ¬ ValidDerivation [φ]

def ParrFabricationDebt_abdae : Prop := ∀ φ : PF, OverclaimedTheorem [φ] → ¬ ClosedProof [φ]

def ParrFabricationDebt_abdba : Prop := ∀ φ : PF, UnformalizedDefinition [φ] → ¬ PaperGrounded [φ]

def ParrFabricationDebt_abdbb : Prop := ∀ x y : PF, CrossDomainLeap [x, y] → ¬ ValidDerivation [y]

def ParrFabricationDebt_abdbc : Prop := ∀ x y : PF, UnjustifiedAnalogy [x, y] → Debt y ≠ EmptyDebt

def ParrFabricationDebt_abdbd : Prop := ∀ x y : PF, FalseEquivalence [x, y] → UnpaidFabrication [y]

def ParrFabricationDebt_abdbe : Prop := ∀ x y : PF, UnprovedIsomorphism [x, y] → ¬ ClosedProof [y]

def ParrFabricationDebt_abdca : Prop := ∀ x y : PF, FabricatedBridge [x, y] → ¬ PaperGrounded [y]

def ParrFabricationDebt_abdcb : Prop := ∀ f : PF, UncheckedLedger [f] → Debt f ≠ EmptyDebt

def ParrFabricationDebt_abdcc : Prop := ∀ f : PF, FabricatedLedger [f] → ¬ PaperGrounded [f]

def ParrFabricationDebt_abdcd : Prop := ∀ f : PF, BrokenAuditTrail [f] → UnpaidFabrication [f]

def ParrFabricationDebt_abdce : Prop := ∀ f : PF, MissingReceipt [f] → ¬ ValidDerivation [f]

def ParrFabricationDebt_abdda : Prop := ∀ f : PF, ForgedReceipt [f] → ¬ ClosedProof [f]

def ParrFabricationDebt_abddb : Prop := ∀ φ : PF, MissingQuantifierBound [φ] → Debt φ ≠ EmptyDebt

def ParrFabricationDebt_abddc : Prop := ∀ φ : PF, UncheckedHypothesis [φ] → ¬ GenuineProof [φ]

def ParrFabricationDebt_abddd : Prop := ∀ φ : PF, PlaceholderProof [φ] → UnpaidFabrication [φ]

def ParrFabricationDebt_abdde : Prop := ∀ φ : PF, StubTheorem [φ] → ¬ ValidDerivation [φ]

def ParrFabricationDebt_abdea : Prop := ∀ φ : PF, HandWavedStep [φ] → ¬ ClosedProof [φ]

def ParrFabricationDebt_abdeb : Prop := ∀ φ : PF, InformalLeap [φ] → ¬ PaperGrounded [φ]

def ParrFabricationDebt_abdec : Prop := ∀ x y : PF, MissingFunctor [x, y] → ¬ ValidDerivation [y]

def ParrFabricationDebt_abded : Prop := ∀ x y : PF, UncheckedMorphism [x, y] → Debt y ≠ EmptyDebt

def ParrFabricationDebt_abdee : Prop := ∀ x y : PF, BrokenAdjunction [x, y] → UnpaidFabrication [y]

def ParrFabricationDebt_abeaa : Prop := ∀ x y : PF, UnprovenReduction [x, y] → ¬ ClosedProof [y]

def ParrFabricationDebt_abeab : Prop := ∀ x y : PF, HollowTranslation [x, y] → ¬ PaperGrounded [y]

def ParrFabricationDebt_abeac : Prop := ∀ f : PF, UnverifiedReceipt [f] → Debt f ≠ EmptyDebt

def ParrFabricationDebt_abead : Prop := ∀ f : PF, HollowReceipt [f] → ¬ PaperGrounded [f]

def ParrFabricationDebt_abeae : Prop := ∀ f : PF, PhantomReceipt [f] → UnpaidFabrication [f]

def ParrFabricationDebt_abeba : Prop := ∀ f : PF, DetachedReceipt [f] → ¬ ValidDerivation [f]

def ParrFabricationDebt_abebb : Prop := ∀ f : PF, StaleReceipt [f] → ¬ ClosedProof [f]

def ParrFabricationDebt_abebc : Prop := ∀ φ : PF, UnverifiedClaim [φ] → Debt φ ≠ EmptyDebt

def ParrFabricationDebt_abebd : Prop := ∀ φ : PF, AssumedLemma [φ] → ¬ GenuineProof [φ]

def ParrFabricationDebt_abebe : Prop := ∀ φ : PF, PrematureTheorem [φ] → UnpaidFabrication [φ]

def ParrFabricationDebt_abeca : Prop := ∀ φ : PF, UngroundedConjecture [φ] → ¬ ValidDerivation [φ]

def ParrFabricationDebt_abecb : Prop := ∀ φ : PF, UnprovedGeneralization [φ] → ¬ ClosedProof [φ]

def ParrFabricationDebt_abecc : Prop := ∀ φ : PF, FabricatedTheorem [φ] → ¬ PaperGrounded [φ]

def ParrFabricationDebt_abecd : Prop := ∀ x y : PF, PhantomMap [x, y] → ¬ ValidDerivation [y]

def ParrFabricationDebt_abece : Prop := ∀ x y : PF, SpuriousLift [x, y] → Debt y ≠ EmptyDebt

def ParrFabricationDebt_abeda : Prop := ∀ x y : PF, UngroundedLowering [x, y] → UnpaidFabrication [y]

def ParrFabricationDebt_abedb : Prop := ∀ x y : PF, FictiveEmbedding [x, y] → ¬ ClosedProof [y]

def ParrFabricationDebt_abedc : Prop := ∀ x y : PF, UnclosedBridge [x, y] → ¬ PaperGrounded [y]

def ParrFabricationDebt_abedd : Prop := ∀ f : PF, TruncatedLedger [f] → Debt f ≠ EmptyDebt

def ParrFabricationDebt_abede : Prop := ∀ f : PF, GapInLedger [f] → ¬ PaperGrounded [f]

def ParrFabricationDebt_abeea : Prop := ∀ f : PF, ForkedLedger [f] → UnpaidFabrication [f]

def ParrFabricationDebt_abeeb : Prop := ∀ f : PF, UnreconciledLedger [f] → ¬ ValidDerivation [f]

def ParrFabricationDebt_abeec : Prop := ∀ f : PF, SpeciousLedger [f] → ¬ ClosedProof [f]

def ParrFabricationDebt_abeed : Prop := ∀ φ : PF, SpeciousLemma [φ] → Debt φ ≠ EmptyDebt

def ParrFabricationDebt_abeee : Prop := ∀ φ : PF, FictiveTheorem [φ] → ¬ GenuineProof [φ]

def ParrFabricationDebt_acaaa : Prop := ∀ φ : PF, PhantomTheorem [φ] → UnpaidFabrication [φ]

def ParrFabricationDebt_acaab : Prop := ∀ φ : PF, HollowTheorem [φ] → ¬ ValidDerivation [φ]

def ParrFabricationDebt_acaac : Prop := ∀ φ : PF, BlankTheorem [φ] → ¬ ClosedProof [φ]

def ParrFabricationDebt_acaad : Prop := ∀ φ : PF, SpuriousTheorem [φ] → ¬ PaperGrounded [φ]

def ParrFabricationDebt_acaae : Prop := ∀ x y : PF, LooseProjection [x, y] → ¬ ValidDerivation [y]

def ParrFabricationDebt_acaba : Prop := ∀ x y : PF, SkewedMap [x, y] → Debt y ≠ EmptyDebt

def ParrFabricationDebt_acabb : Prop := ∀ x y : PF, DriftFunctor [x, y] → UnpaidFabrication [y]

def ParrFabricationDebt_acabc : Prop := ∀ x y : PF, VoidBridge [x, y] → ¬ ClosedProof [y]

def ParrFabricationDebt_acabd : Prop := ∀ x y : PF, UnverifiedMap [x, y] → ¬ PaperGrounded [y]

def ParrFabricationDebt_acabe : Prop := ∀ f : PF, UnanchoredLedger [f] → Debt f ≠ EmptyDebt

def ParrFabricationDebt_acaca : Prop := ∀ f : PF, BlindLedger [f] → ¬ PaperGrounded [f]

def ParrFabricationDebt_acacb : Prop := ∀ f : PF, FictiveLedger [f] → UnpaidFabrication [f]

def ParrFabricationDebt_acacc : Prop := ∀ f : PF, UnsealedLedger [f] → ¬ ValidDerivation [f]

def ParrFabricationDebt_acacd : Prop := ∀ f : PF, VoidLedger [f] → ¬ ClosedProof [f]

def ParrFabricationDebt_acace : Prop := ∀ φ : PF, UnbackedTheorem [φ] → Debt φ ≠ EmptyDebt

def ParrFabricationDebt_acada : Prop := ∀ φ : PF, DetachedTheorem [φ] → ¬ GenuineProof [φ]

def ParrFabricationDebt_acadb : Prop := ∀ φ : PF, UnclosedTheorem [φ] → UnpaidFabrication [φ]

def ParrFabricationDebt_acadc : Prop := ∀ φ : PF, UnstatedDomain [φ] → ¬ ValidDerivation [φ]

def ParrFabricationDebt_acadd : Prop := ∀ φ : PF, UnstatedCodomain [φ] → ¬ ClosedProof [φ]

def ParrFabricationDebt_acade : Prop := ∀ φ : PF, UnstatedCarrier [φ] → ¬ PaperGrounded [φ]

def ParrFabricationDebt_acaea : Prop := ∀ x y : PF, PrematureMap [x, y] → ¬ ValidDerivation [y]

def ParrFabricationDebt_acaeb : Prop := ∀ x y : PF, DetachedMap [x, y] → Debt y ≠ EmptyDebt

def ParrFabricationDebt_acaec : Prop := ∀ x y : PF, OrphanMap [x, y] → UnpaidFabrication [y]

def ParrFabricationDebt_acaed : Prop := ∀ x y : PF, BlankMap [x, y] → ¬ ClosedProof [y]

def ParrFabricationDebt_acaee : Prop := ∀ x y : PF, UnprovedMap [x, y] → ¬ PaperGrounded [y]

def ParrFabricationDebt_acbaa : Prop := ∀ f : PF, ErroneousLedger [f] → Debt f ≠ EmptyDebt

def ParrFabricationDebt_acbab : Prop := ∀ f : PF, UnprovedLedger [f] → ¬ PaperGrounded [f]

def ParrFabricationDebt_acbac : Prop := ∀ f : PF, DisputedLedger [f] → UnpaidFabrication [f]

def ParrFabricationDebt_acbad : Prop := ∀ f : PF, UncheckedTrail [f] → ¬ ValidDerivation [f]

def ParrFabricationDebt_acbae : Prop := ∀ f : PF, UnclosedLedger [f] → ¬ ClosedProof [f]

def ParrFabricationDebt_acbba : Prop := ∀ φ : PF, AmbiguousSymbol [φ] → Debt φ ≠ EmptyDebt

def ParrFabricationDebt_acbbb : Prop := ∀ φ : PF, OverloadedTerm [φ] → ¬ GenuineProof [φ]

def ParrFabricationDebt_acbbc : Prop := ∀ φ : PF, ShiftOfMeaning [φ] → UnpaidFabrication [φ]

def ParrFabricationDebt_acbbd : Prop := ∀ φ : PF, UnanchoredNotation [φ] → ¬ ValidDerivation [φ]

def ParrFabricationDebt_acbbe : Prop := ∀ φ : PF, UndefinedPredicate [φ] → ¬ ClosedProof [φ]

def ParrFabricationDebt_acbca : Prop := ∀ φ : PF, DanglingRelation [φ] → ¬ PaperGrounded [φ]

def ParrFabricationDebt_acbcb : Prop := ∀ x y : PF, CrossDomainLeap [x, y] → ¬ ValidDerivation [y]

def ParrFabricationDebt_acbcc : Prop := ∀ x y : PF, UnjustifiedAnalogy [x, y] → Debt y ≠ EmptyDebt

def ParrFabricationDebt_acbcd : Prop := ∀ x y : PF, FalseEquivalence [x, y] → UnpaidFabrication [y]

def ParrFabricationDebt_acbce : Prop := ∀ x y : PF, UnprovedIsomorphism [x, y] → ¬ ClosedProof [y]

def ParrFabricationDebt_acbda : Prop := ∀ x y : PF, FabricatedBridge [x, y] → ¬ PaperGrounded [y]

def ParrFabricationDebt_acbdb : Prop := ∀ f : PF, UncheckedFolio [f] → Debt f ≠ EmptyDebt

def ParrFabricationDebt_acbdc : Prop := ∀ f : PF, FabricatedFolio [f] → ¬ PaperGrounded [f]

def ParrFabricationDebt_acbdd : Prop := ∀ f : PF, SpeciousFolio [f] → UnpaidFabrication [f]

def ParrFabricationDebt_acbde : Prop := ∀ f : PF, FictiveFolio [f] → ¬ ValidDerivation [f]

def ParrFabricationDebt_acbea : Prop := ∀ f : PF, PhantomFolio [f] → ¬ ClosedProof [f]

def ParrFabricationDebt_acbeb : Prop := ∀ φ : PF, UnboundVariable [φ] → Debt φ ≠ EmptyDebt

def ParrFabricationDebt_acbec : Prop := ∀ φ : PF, IllTypedClaim [φ] → ¬ GenuineProof [φ]

def ParrFabricationDebt_acbed : Prop := ∀ φ : PF, SortMismatch [φ] → UnpaidFabrication [φ]

def ParrFabricationDebt_acbee : Prop := ∀ φ : PF, CategoryError [φ] → ¬ ValidDerivation [φ]

def ParrFabricationDebt_accaa : Prop := ∀ φ : PF, ArityClash [φ] → Debt φ ≠ EmptyDebt

def ParrFabricationDebt_accab : Prop := ∀ φ : PF, UnresolvedName [φ] → ¬ ClosedProof [φ]

def ParrFabricationDebt_accac : Prop := ∀ φ : PF, ShadowedSymbol [φ] → UnpaidFabrication [φ]

def ParrFabricationDebt_accad : Prop := ∀ φ : PF, CollidingLabel [φ] → ¬ ValidDerivation [φ]

def ParrFabricationDebt_accae : Prop := ∀ φ : PF, OpaqueDefinition [φ] → ¬ PaperGrounded [φ]

def ParrFabricationDebt_accba : Prop := ∀ f : PF, HollowFolio [f] → Debt f ≠ EmptyDebt

def ParrFabricationDebt_accbb : Prop := ∀ f : PF, UnprovedFolio [f] → ¬ ValidDerivation [f]

def ParrFabricationDebt_accbc : Prop := ∀ f : PF, UngroundedFolio [f] → UnpaidFabrication [f]

def ParrFabricationDebt_accbd : Prop := ∀ f : PF, DetachedFolio [f] → ¬ PaperGrounded [f]

def ParrFabricationDebt_accbe : Prop := ∀ f : PF, OrphanFolio [f] → ¬ ClosedProof [f]

def ParrFabricationDebt_accca : Prop := ∀ φ : PF, CircularDefinition [φ] → Debt φ ≠ EmptyDebt

def ParrFabricationDebt_acccb : Prop := ∀ φ : PF, ImpureDefinition [φ] → ¬ ClosedProof [φ]

def ParrFabricationDebt_acccc : Prop := ∀ φ : PF, UncheckedDefinition [φ] → UnpaidFabrication [φ]

def ParrFabricationDebt_acccd : Prop := ∀ φ : PF, FabricatedDefinition [φ] → ¬ ValidDerivation [φ]

def ParrFabricationDebt_accce : Prop := ∀ φ : PF, SpeciousDefinition [φ] → ¬ PaperGrounded [φ]

def ParrFabricationDebt_accda : Prop := ∀ f : PF, DriftFolio [f] → Debt f ≠ EmptyDebt

def ParrFabricationDebt_accdb : Prop := ∀ f : PF, SkewedFolio [f] → ¬ ValidDerivation [f]

def ParrFabricationDebt_accdc : Prop := ∀ f : PF, LooseFolio [f] → UnpaidFabrication [f]

def ParrFabricationDebt_accdd : Prop := ∀ f : PF, VoidFolio [f] → ¬ PaperGrounded [f]

def ParrFabricationDebt_accde : Prop := ∀ f : PF, UnclosedFolio [f] → ¬ ClosedProof [f]

def ParrFabricationDebt_accea : Prop := ∀ φ : PF, HollowDefinition [φ] → Debt φ ≠ EmptyDebt

def ParrFabricationDebt_acceb : Prop := ∀ φ : PF, UnclosedDefinition [φ] → ¬ ClosedProof [φ]

def ParrFabricationDebt_accec : Prop := ∀ φ : PF, AttestedWithoutProof [φ] → UnpaidFabrication [φ]

def ParrFabricationDebt_acced : Prop := ∀ φ : PF, ClaimedClosedWithoutKernel [φ] → ¬ ValidDerivation [φ]

def ParrFabricationDebt_accee : Prop := ∀ φ : PF, PrematureClosure [φ] → ¬ PaperGrounded [φ]

def ParrFabricationDebt_acdaa : Prop := ∀ f : PF, UnverifiedFolio [f] → Debt f ≠ EmptyDebt

def ParrFabricationDebt_acdab : Prop := ∀ f : PF, PrematureFolio [f] → ¬ ValidDerivation [f]

def ParrFabricationDebt_acdac : Prop := ∀ f : PF, StaleFolio [f] → UnpaidFabrication [f]

def ParrFabricationDebt_acdad : Prop := ∀ f : PF, ErroneousFolio [f] → ¬ PaperGrounded [f]

def ParrFabricationDebt_acdae : Prop := ∀ f : PF, DisputedFolio [f] → ¬ ClosedProof [f]

def ParrFabricationDebt_acdba : Prop := ∀ φ : PF, FalseClosure [φ] → Debt φ ≠ EmptyDebt

def ParrFabricationDebt_acdbb : Prop := ∀ φ : PF, CosmeticClosure [φ] → ¬ ClosedProof [φ]

def ParrFabricationDebt_acdbc : Prop := ∀ φ : PF, SummaryDrift [φ] → UnpaidFabrication [φ]

def ParrFabricationDebt_acdbd : Prop := ∀ φ : PF, AbstractOverclaim [φ] → ¬ ValidDerivation [φ]

def ParrFabricationDebt_acdbe : Prop := ∀ φ : PF, IntroductionInflation [φ] → ¬ PaperGrounded [φ]

def ParrFabricationDebt_acdca : Prop := ∀ f : PF, ClippedFolio [f] → Debt f ≠ EmptyDebt

def ParrFabricationDebt_acdcb : Prop := ∀ f : PF, TruncatedFolio [f] → ¬ ValidDerivation [f]

def ParrFabricationDebt_acdcc : Prop := ∀ f : PF, BlurredFolio [f] → UnpaidFabrication [f]

def ParrFabricationDebt_acdcd : Prop := ∀ f : PF, FadedFolio [f] → ¬ PaperGrounded [f]

def ParrFabricationDebt_acdce : Prop := ∀ f : PF, UncheckedSource [f] → ¬ ClosedProof [f]

def ParrFabricationDebt_acdda : Prop := ∀ φ : PF, ConclusionBluff [φ] → Debt φ ≠ EmptyDebt

def ParrFabricationDebt_acddb : Prop := ∀ φ : PF, UnbackedSummary [φ] → ¬ ClosedProof [φ]

def ParrFabricationDebt_acddc : Prop := ∀ φ : PF, InflatedClaim [φ] → UnpaidFabrication [φ]

def ParrFabricationDebt_acddd : Prop := ∀ φ : PF, ExaggeratedScope [φ] → ¬ ValidDerivation [φ]

def ParrFabricationDebt_acdde : Prop := ∀ φ : PF, UnwarrantedGenerality [φ] → ¬ PaperGrounded [φ]

def ParrFabricationDebt_acdea : Prop := ∀ f : PF, UncheckedLedger [f] → Debt f ≠ EmptyDebt

def ParrFabricationDebt_acdeb : Prop := ∀ f : PF, FabricatedLedger [f] → ¬ ValidDerivation [f]

def ParrFabricationDebt_acdec : Prop := ∀ f : PF, BrokenAuditTrail [f] → UnpaidFabrication [f]

def ParrFabricationDebt_acded : Prop := ∀ f : PF, MissingReceipt [f] → ¬ PaperGrounded [f]

def ParrFabricationDebt_acdee : Prop := ∀ f : PF, ForgedReceipt [f] → ¬ ClosedProof [f]

def ParrFabricationDebt_aceaa : Prop := ∀ φ : PF, UnprovedCompleteness [φ] → Debt φ ≠ EmptyDebt

def ParrFabricationDebt_aceab : Prop := ∀ φ : PF, FabricatedCompleteness [φ] → ¬ ClosedProof [φ]

def ParrFabricationDebt_aceac : Prop := ∀ φ : PF, SpeciousSoundness [φ] → UnpaidFabrication [φ]

def ParrFabricationDebt_acead : Prop := ∀ φ : PF, UnprovedSoundness [φ] → ¬ ValidDerivation [φ]

def ParrFabricationDebt_aceae : Prop := ∀ φ : PF, HollowSoundness [φ] → ¬ PaperGrounded [φ]

def ParrFabricationDebt_aceba : Prop := ∀ f : PF, UnverifiedReceipt [f] → Debt f ≠ EmptyDebt

def ParrFabricationDebt_acebb : Prop := ∀ f : PF, HollowReceipt [f] → ¬ ValidDerivation [f]

def ParrFabricationDebt_acebc : Prop := ∀ f : PF, PhantomReceipt [f] → UnpaidFabrication [f]

def ParrFabricationDebt_acebd : Prop := ∀ f : PF, DetachedReceipt [f] → ¬ PaperGrounded [f]

def ParrFabricationDebt_acebe : Prop := ∀ f : PF, StaleReceipt [f] → ¬ ClosedProof [f]

def ParrFabricationDebt_aceca : Prop := ∀ φ : PF, PhantomSoundness [φ] → Debt φ ≠ EmptyDebt

def ParrFabricationDebt_acecb : Prop := ∀ φ : PF, FictiveSoundness [φ] → ¬ ClosedProof [φ]

def ParrFabricationDebt_acecc : Prop := ∀ φ : PF, UncheckedSoundness [φ] → UnpaidFabrication [φ]

def ParrFabricationDebt_acecd : Prop := ∀ φ : PF, ClaimedTotality [φ] → ¬ ValidDerivation [φ]

def ParrFabricationDebt_acece : Prop := ∀ φ : PF, UnprovedTotality [φ] → ¬ PaperGrounded [φ]

def ParrFabricationDebt_aceda : Prop := ∀ f : PF, TruncatedLedger [f] → Debt f ≠ EmptyDebt

def ParrFabricationDebt_acedb : Prop := ∀ f : PF, GapInLedger [f] → ¬ ValidDerivation [f]

def ParrFabricationDebt_acedc : Prop := ∀ f : PF, ForkedLedger [f] → UnpaidFabrication [f]

def ParrFabricationDebt_acedd : Prop := ∀ f : PF, UnreconciledLedger [f] → ¬ PaperGrounded [f]

def ParrFabricationDebt_acede : Prop := ∀ f : PF, SpeciousLedger [f] → ¬ ClosedProof [f]

def ParrFabricationDebt_aceea : Prop := ∀ φ : PF, FabricatedTotality [φ] → Debt φ ≠ EmptyDebt

def ParrFabricationDebt_aceeb : Prop := ∀ φ : PF, UnclosedTotality [φ] → ¬ ClosedProof [φ]

def ParrFabricationDebt_aceec : Prop := ∀ φ : PF, FabricatedCitation [φ] → UnpaidFabrication [φ]

def ParrFabricationDebt_aceed : Prop := ∀ φ : PF, MissingCitation [φ] → ¬ ValidDerivation [φ]

def ParrFabricationDebt_aceee : Prop := ∀ φ : PF, MisquotedClaim [φ] → ¬ PaperGrounded [φ]

def ParrFabricationDebt_adaaa : Prop := ∀ f : PF, UnanchoredLedger [f] → Debt f ≠ EmptyDebt

def ParrFabricationDebt_adaab : Prop := ∀ f : PF, BlindLedger [f] → ¬ ValidDerivation [f]

def ParrFabricationDebt_adaac : Prop := ∀ f : PF, FictiveLedger [f] → UnpaidFabrication [f]

def ParrFabricationDebt_adaad : Prop := ∀ f : PF, UnsealedLedger [f] → ¬ PaperGrounded [f]

def ParrFabricationDebt_adaae : Prop := ∀ f : PF, VoidLedger [f] → ¬ ClosedProof [f]

def ParrFabricationDebt_adaba : Prop := ∀ φ : PF, OutOfContextClaim [φ] → Debt φ ≠ EmptyDebt

def ParrFabricationDebt_adabb : Prop := ∀ φ : PF, DistortedQuote [φ] → ¬ ClosedProof [φ]

def ParrFabricationDebt_adabc : Prop := ∀ φ : PF, UnverifiedReference [φ] → UnpaidFabrication [φ]

def ParrFabricationDebt_adabd : Prop := ∀ φ : PF, PhantomReference [φ] → ¬ ValidDerivation [φ]

def ParrFabricationDebt_adabe : Prop := ∀ φ : PF, HollowReference [φ] → ¬ PaperGrounded [φ]

def ParrFabricationDebt_adaca : Prop := ∀ f : PF, ErroneousLedger [f] → Debt f ≠ EmptyDebt

def ParrFabricationDebt_adacb : Prop := ∀ f : PF, UnprovedLedger [f] → ¬ ValidDerivation [f]

def ParrFabricationDebt_adacc : Prop := ∀ f : PF, DisputedLedger [f] → UnpaidFabrication [f]

def ParrFabricationDebt_adacd : Prop := ∀ f : PF, UncheckedTrail [f] → ¬ PaperGrounded [f]

def ParrFabricationDebt_adace : Prop := ∀ f : PF, UnclosedLedger [f] → ¬ ClosedProof [f]

def ParrFabricationDebt_adada : Prop := ∀ φ : PF, FictiveReference [φ] → Debt φ ≠ EmptyDebt

def ParrFabricationDebt_adadb : Prop := ∀ φ : PF, SpuriousReference [φ] → ¬ ClosedProof [φ]

def ParrFabricationDebt_adadc : Prop := ∀ φ : PF, DetachedReference [φ] → UnpaidFabrication [φ]

def ParrFabricationDebt_adadd : Prop := ∀ φ : PF, OrphanReference [φ] → ¬ ValidDerivation [φ]

def ParrFabricationDebt_adade : Prop := ∀ φ : PF, CircularReference [φ] → ¬ PaperGrounded [φ]

def ParrFabricationDebt_adaea : Prop := ∀ f : PF, UncheckedFolio [f] → Debt f ≠ EmptyDebt

def ParrFabricationDebt_adaeb : Prop := ∀ f : PF, FabricatedFolio [f] → ¬ ValidDerivation [f]

def ParrFabricationDebt_adaec : Prop := ∀ f : PF, SpeciousFolio [f] → UnpaidFabrication [f]

def ParrFabricationDebt_adaed : Prop := ∀ f : PF, FictiveFolio [f] → ¬ PaperGrounded [f]

def ParrFabricationDebt_adaee : Prop := ∀ f : PF, PhantomFolio [f] → ¬ ClosedProof [f]

def ParrFabricationDebt_adbaa : Prop := ∀ Δ : PF, ¬ HasFabrication [Δ] → ¬ HasPalimpsestDebt [Δ] → ¬ HasWeldClash [Δ] → ¬ HasVacuousSeal [Δ] → ¬ HasTwistDrift [Δ] → ¬ HasFibreDebt [Δ] → CleanPaper [Δ]

def ParrFabricationDebt_adbab : Prop := ∀ Δ : PF, HasPalimpsestDebt [Δ] → Debt Δ ≠ EmptyDebt

def ParrFabricationDebt_adbac : Prop := ∀ Δ : PF, HasWeldClash [Δ] → ¬ CleanPaper [Δ]

def ParrFabricationDebt_adbad : Prop := ∀ Δ : PF, HasVacuousSeal [Δ] → UnpaidFabrication [Δ]

def ParrFabricationDebt_adbae : Prop := ∀ Δ : PF, HasTwistDrift [Δ] → ¬ ValidDerivation [Δ]

def ParrFabricationDebt_adbba : Prop := ∀ Δ : PF, HasFibreDebt [Δ] → ¬ PaperGrounded [Δ]

def ParrFabricationDebt_adbbb : Prop := ∀ Δ : PF, HasFabrication [Δ] → ¬ ClosedProof [Δ]

def ParrFabricationDebt_adbbc : Prop := ∀ Δ : PF, CleanPaper [Δ] → Debt Δ = EmptyDebt

def ParrFabricationDebt_adbbd : Prop := ∀ Δ : PF, CleanPaper [Δ] → ¬ HasFabrication [Δ]

def ParrFabricationDebt_adbbe : Prop := ∀ Δ : PF, CleanPaper [Δ] → PaperGrounded [Δ]

def ParrFabricationDebt_adbca : Prop := ∀ Δ : PF, CleanPaper [Δ] → ClosedProof [Δ]

def ParrFabricationDebt_adbcb : Prop := ∀ Δ : PF, CleanPaper [Δ] → ValidDerivation [Δ]

def ParrFabricationDebt_adbcc : Prop := ∀ a b : PF, QuillWeld [a, b] → HasFabrication [a] → Debt (quillWeld a b) ≠ EmptyDebt

def ParrFabricationDebt_adbcd : Prop := ∀ a b : PF, FibreJoin [a, b] → HasPalimpsestDebt [a] → Debt (fibreJoin a b) ≠ EmptyDebt

def ParrFabricationDebt_adbce : Prop := ∀ σ φ : PF, SealStep [σ, φ] → HasWeldClash [φ] → Debt (sealStep σ φ) ≠ EmptyDebt

def ParrFabricationDebt_adbda : Prop := ∀ f g : PF, PalimpsestErasure [f, g] → HasVacuousSeal [f] → Debt f ≠ EmptyDebt

def ParrFabricationDebt_adbdb : Prop := ∀ x : PF, ParchmentTwist [x] → HasTwistDrift [x] → Debt x ≠ EmptyDebt

def ParrFabricationDebt_adbdc : Prop := ∀ f φ : PF, QuillStep [f, φ] → CleanPaper [quillStep f φ] → ¬ Fabricated [f, φ]

def ParrFabricationDebt_adbdd : Prop := ∀ f φ : PF, QuillStep [f, φ] → CleanPaper [quillStep f φ] → PaperGrounded [f, φ]

def ParrFabricationDebt_adbde : Prop := ∀ f φ : PF, QuillStep [f, φ] → CleanPaper [quillStep f φ] → HasAntecedentFolio [f, φ]

def ParrFabricationDebt_adbea : Prop := ∀ f g φ : PF, PalimpsestErasure [f, g] → CleanPaper [f] → ¬ GhostTrace [f, g, φ]

def ParrFabricationDebt_adbeb : Prop := ∀ c d : PF, QuillWeld [c, d] → CleanPaper [quillWeld c d] → ¬ Clash [c, d]

def ParrFabricationDebt_adbec : Prop := ∀ σ φ : PF, SealStep [σ, φ] → CleanPaper [sealStep σ φ] → ¬ VacuousSeal [σ]

def ParrFabricationDebt_adbed : Prop := ∀ x : PF, ParchmentTwist [x] → CleanPaper [x] → ¬ InvertedAttribution [x]

def ParrFabricationDebt_adbee : Prop := ∀ a b : PF, MarginaliaFibre [a, b] → CleanPaper [fibreJoin a b] → CleanPaper [a]

def ParrFabricationDebt_adcaa : Prop := ∀ a b : PF, MarginaliaFibre [a, b] → CleanPaper [fibreJoin a b] → CleanPaper [b]

def ParrFabricationDebt_adcab : Prop := ∀ a b : PF, MarginaliaFibre [a, b] → CleanPaper [fibreJoin a b] → ¬ UnanchoredGloss [a, b]

def ParrFabricationDebt_adcac : Prop := ∀ φ : PF, UnbackedReference [φ] → ¬ CleanPaper [φ]

def ParrFabricationDebt_adcad : Prop := ∀ Δ : PF, HasFibreDebt [Δ] → Debt Δ ≠ EmptyDebt

def ParrFabricationDebt_adcae : Prop := ∀ Δ : PF, HasFabrication [Δ] → ¬ CleanPaper [Δ]

def ParrFabricationDebt_adcba : Prop := ∀ Δ : PF, HasPalimpsestDebt [Δ] → UnpaidFabrication [Δ]

def ParrFabricationDebt_adcbb : Prop := ∀ Δ : PF, HasWeldClash [Δ] → ¬ ValidDerivation [Δ]

def ParrFabricationDebt_adcbc : Prop := ∀ Δ : PF, HasVacuousSeal [Δ] → ¬ PaperGrounded [Δ]

def ParrFabricationDebt_adcbd : Prop := ∀ Δ : PF, HasTwistDrift [Δ] → ¬ ClosedProof [Δ]

def ParrFabricationDebt_adcbe : Prop := ∀ Δ : PF, CleanPaper [Δ] → Debt Δ = EmptyDebt

def ParrFabricationDebt_adcca : Prop := ∀ Δ : PF, CleanPaper [Δ] → ¬ HasFabrication [Δ]

def ParrFabricationDebt_adccb : Prop := ∀ Δ : PF, CleanPaper [Δ] → PaperGrounded [Δ]

def ParrFabricationDebt_adccc : Prop := ∀ Δ : PF, CleanPaper [Δ] → ClosedProof [Δ]

def ParrFabricationDebt_adccd : Prop := ∀ Δ : PF, CleanPaper [Δ] → ValidDerivation [Δ]

def ParrFabricationDebt_adcce : Prop := ∀ a b : PF, QuillWeld [a, b] → HasTwistDrift [a] → Debt (quillWeld a b) ≠ EmptyDebt

def ParrFabricationDebt_adcda : Prop := ∀ a b : PF, FibreJoin [a, b] → HasFibreDebt [a] → Debt (fibreJoin a b) ≠ EmptyDebt

def ParrFabricationDebt_adcdb : Prop := ∀ σ φ : PF, SealStep [σ, φ] → HasFabrication [φ] → Debt (sealStep σ φ) ≠ EmptyDebt

def ParrFabricationDebt_adcdc : Prop := ∀ f g : PF, PalimpsestErasure [f, g] → HasPalimpsestDebt [f] → Debt f ≠ EmptyDebt

def ParrFabricationDebt_adcdd : Prop := ∀ x : PF, ParchmentTwist [x] → HasWeldClash [x] → Debt x ≠ EmptyDebt

def ParrFabricationDebt_adcde : Prop := ∀ f φ : PF, QuillStep [f, φ] → CleanPaper [quillStep f φ] → ¬ Fabricated [f, φ]

def ParrFabricationDebt_adcea : Prop := ∀ f φ : PF, QuillStep [f, φ] → CleanPaper [quillStep f φ] → PaperGrounded [f, φ]

def ParrFabricationDebt_adceb : Prop := ∀ f φ : PF, QuillStep [f, φ] → CleanPaper [quillStep f φ] → HasAntecedentFolio [f, φ]

def ParrFabricationDebt_adcec : Prop := ∀ f g φ : PF, PalimpsestErasure [f, g] → CleanPaper [f] → ¬ GhostTrace [f, g, φ]

def ParrFabricationDebt_adced : Prop := ∀ c d : PF, QuillWeld [c, d] → CleanPaper [quillWeld c d] → ¬ Clash [c, d]

def ParrFabricationDebt_adcee : Prop := ∀ σ φ : PF, SealStep [σ, φ] → CleanPaper [sealStep σ φ] → ¬ VacuousSeal [σ]

def ParrFabricationDebt_addaa : Prop := ∀ x : PF, ParchmentTwist [x] → CleanPaper [x] → ¬ InvertedAttribution [x]

def ParrFabricationDebt_addab : Prop := ∀ a b : PF, MarginaliaFibre [a, b] → CleanPaper [fibreJoin a b] → CleanPaper [a]

def ParrFabricationDebt_addac : Prop := ∀ a b : PF, MarginaliaFibre [a, b] → CleanPaper [fibreJoin a b] → CleanPaper [b]

def ParrFabricationDebt_addad : Prop := ∀ a b : PF, MarginaliaFibre [a, b] → CleanPaper [fibreJoin a b] → ¬ UnanchoredGloss [a, b]

def ParrFabricationDebt_addae : Prop := ∀ φ : PF, UngroundedReference [φ] → ¬ CleanPaper [φ]

def ParrFabricationDebt_addba : Prop := ∀ Δ : PF, HasVacuousSeal [Δ] → Debt Δ ≠ EmptyDebt

def ParrFabricationDebt_addbb : Prop := ∀ Δ : PF, HasTwistDrift [Δ] → ¬ CleanPaper [Δ]

def ParrFabricationDebt_addbc : Prop := ∀ Δ : PF, HasFibreDebt [Δ] → UnpaidFabrication [Δ]

def ParrFabricationDebt_addbd : Prop := ∀ Δ : PF, HasFabrication [Δ] → ¬ ValidDerivation [Δ]

def ParrFabricationDebt_addbe : Prop := ∀ Δ : PF, HasPalimpsestDebt [Δ] → ¬ PaperGrounded [Δ]

def ParrFabricationDebt_addca : Prop := ∀ Δ : PF, HasWeldClash [Δ] → ¬ ClosedProof [Δ]

def ParrFabricationDebt_addcb : Prop := ∀ Δ : PF, CleanPaper [Δ] → Debt Δ = EmptyDebt

def ParrFabricationDebt_addcc : Prop := ∀ Δ : PF, CleanPaper [Δ] → ¬ HasFabrication [Δ]

def ParrFabricationDebt_addcd : Prop := ∀ Δ : PF, CleanPaper [Δ] → PaperGrounded [Δ]

def ParrFabricationDebt_addce : Prop := ∀ Δ : PF, CleanPaper [Δ] → ClosedProof [Δ]

def ParrFabricationDebt_addda : Prop := ∀ Δ : PF, CleanPaper [Δ] → ValidDerivation [Δ]

def ParrFabricationDebt_adddb : Prop := ∀ a b : PF, QuillWeld [a, b] → HasWeldClash [a] → Debt (quillWeld a b) ≠ EmptyDebt

def ParrFabricationDebt_adddc : Prop := ∀ a b : PF, FibreJoin [a, b] → HasVacuousSeal [a] → Debt (fibreJoin a b) ≠ EmptyDebt

def ParrFabricationDebt_adddd : Prop := ∀ σ φ : PF, SealStep [σ, φ] → HasTwistDrift [φ] → Debt (sealStep σ φ) ≠ EmptyDebt

def ParrFabricationDebt_addde : Prop := ∀ f g : PF, PalimpsestErasure [f, g] → HasFibreDebt [f] → Debt f ≠ EmptyDebt

def ParrFabricationDebt_addea : Prop := ∀ x : PF, ParchmentTwist [x] → HasFabrication [x] → Debt x ≠ EmptyDebt

def ParrFabricationDebt_addeb : Prop := ∀ f φ : PF, QuillStep [f, φ] → CleanPaper [quillStep f φ] → ¬ Fabricated [f, φ]

def ParrFabricationDebt_addec : Prop := ∀ f φ : PF, QuillStep [f, φ] → CleanPaper [quillStep f φ] → PaperGrounded [f, φ]

def ParrFabricationDebt_added : Prop := ∀ f φ : PF, QuillStep [f, φ] → CleanPaper [quillStep f φ] → HasAntecedentFolio [f, φ]

def ParrFabricationDebt_addee : Prop := ∀ f g φ : PF, PalimpsestErasure [f, g] → CleanPaper [f] → ¬ GhostTrace [f, g, φ]

def ParrFabricationDebt_adeaa : Prop := ∀ c d : PF, QuillWeld [c, d] → CleanPaper [quillWeld c d] → ¬ Clash [c, d]

def ParrFabricationDebt_adeab : Prop := ∀ σ φ : PF, SealStep [σ, φ] → CleanPaper [sealStep σ φ] → ¬ VacuousSeal [σ]

def ParrFabricationDebt_adeac : Prop := ∀ x : PF, ParchmentTwist [x] → CleanPaper [x] → ¬ InvertedAttribution [x]

def ParrFabricationDebt_adead : Prop := ∀ a b : PF, MarginaliaFibre [a, b] → CleanPaper [fibreJoin a b] → CleanPaper [a]

def ParrFabricationDebt_adeae : Prop := ∀ a b : PF, MarginaliaFibre [a, b] → CleanPaper [fibreJoin a b] → CleanPaper [b]

def ParrFabricationDebt_adeba : Prop := ∀ a b : PF, MarginaliaFibre [a, b] → CleanPaper [fibreJoin a b] → ¬ UnanchoredGloss [a, b]

def ParrFabricationDebt_adebb : Prop := ∀ φ : PF, StaleReference [φ] → ¬ CleanPaper [φ]

def ParrFabricationDebt_adebc : Prop := ∀ Δ : PF, HasPalimpsestDebt [Δ] → Debt Δ ≠ EmptyDebt

def ParrFabricationDebt_adebd : Prop := ∀ Δ : PF, HasWeldClash [Δ] → ¬ CleanPaper [Δ]

def ParrFabricationDebt_adebe : Prop := ∀ Δ : PF, HasVacuousSeal [Δ] → UnpaidFabrication [Δ]

def ParrFabricationDebt_adeca : Prop := ∀ Δ : PF, HasTwistDrift [Δ] → ¬ ValidDerivation [Δ]

def ParrFabricationDebt_adecb : Prop := ∀ Δ : PF, HasFibreDebt [Δ] → ¬ PaperGrounded [Δ]

def ParrFabricationDebt_adecc : Prop := ∀ Δ : PF, HasFabrication [Δ] → ¬ ClosedProof [Δ]

def ParrFabricationDebt_adecd : Prop := ∀ Δ : PF, CleanPaper [Δ] → Debt Δ = EmptyDebt

def ParrFabricationDebt_adece : Prop := ∀ Δ : PF, CleanPaper [Δ] → ¬ HasFabrication [Δ]

def ParrFabricationDebt_adeda : Prop := ∀ Δ : PF, CleanPaper [Δ] → PaperGrounded [Δ]

def ParrFabricationDebt_adedb : Prop := ∀ Δ : PF, CleanPaper [Δ] → ClosedProof [Δ]

def ParrFabricationDebt_adedc : Prop := ∀ Δ : PF, CleanPaper [Δ] → ValidDerivation [Δ]

def ParrFabricationDebt_adedd : Prop := ∀ a b : PF, QuillWeld [a, b] → HasFabrication [a] → Debt (quillWeld a b) ≠ EmptyDebt

def ParrFabricationDebt_adede : Prop := ∀ a b : PF, FibreJoin [a, b] → HasPalimpsestDebt [a] → Debt (fibreJoin a b) ≠ EmptyDebt

def ParrFabricationDebt_adeea : Prop := ∀ σ φ : PF, SealStep [σ, φ] → HasWeldClash [φ] → Debt (sealStep σ φ) ≠ EmptyDebt

def ParrFabricationDebt_adeeb : Prop := ∀ f g : PF, PalimpsestErasure [f, g] → HasVacuousSeal [f] → Debt f ≠ EmptyDebt

def ParrFabricationDebt_adeec : Prop := ∀ x : PF, ParchmentTwist [x] → HasTwistDrift [x] → Debt x ≠ EmptyDebt

def ParrFabricationDebt_adeed : Prop := ∀ f φ : PF, QuillStep [f, φ] → CleanPaper [quillStep f φ] → ¬ Fabricated [f, φ]

def ParrFabricationDebt_adeee : Prop := ∀ f φ : PF, QuillStep [f, φ] → CleanPaper [quillStep f φ] → PaperGrounded [f, φ]


end ParrFolio
