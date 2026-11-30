import CoreGraphics
@testable import Handover_V4
import Testing

struct DashboardPresentationStateTests {
    private let details = ISBARSectionID.detailSections

    @Test func freshHandoverShowsEveryDetailFromTheIntroduction() {
        let state = DashboardPresentationState()
        #expect(state.allExpanded)
        #expect(state.focusedSection == .introduction)
    }

    @Test func allCollapsesThenRestoresOnlyDetailSections() {
        var state = DashboardPresentationState()
        state.toggleAll()
        #expect(state.expandedSections.isEmpty && state.focusedSection == nil)
        state.toggleAll()
        #expect(state.expandedSections == Set(details))
        #expect(!state.isExpanded(.introduction))
    }

    @Test func railFocusOpensThenClosesASection() {
        var state = DashboardPresentationState()
        state.toggleAll()
        state.focus(.assessment)
        #expect(state.expandedSections == [.assessment] && state.focusedSection == .assessment)
        state.focus(.assessment)
        #expect(state.expandedSections.isEmpty && state.focusedSection == nil)
    }

    @Test func sectionsChangeIndependently() {
        var state = DashboardPresentationState()
        state.toggleAll()
        state.focus(.background)
        state.focus(.recommendation)
        state.setExpanded(false, for: .recommendation)
        #expect(state.expandedSections == [.background])
        #expect(state.focusedSection == nil)
    }

    @Test func introductionIsPermanentAndNeverExpands() {
        var state = DashboardPresentationState()
        state.toggleAll()
        state.setExpanded(true, for: .introduction)
        state.focus(.introduction)
        #expect(state.expandedSections.isEmpty)
        #expect(state.focusedSection == .introduction)
    }
}

struct DashboardBoardTests {
    @Test func dropTakesTheDestinationsPosition() {
        var board = DashboardBoardState()
        let movedDown = board.moveSection(.situation, toPositionOf: .recommendation)
        #expect(movedDown && board.order == [.background, .assessment, .recommendation, .situation])
        let movedBack = board.moveSection(.situation, toPositionOf: .background)
        #expect(movedBack && board.order == ISBARSectionID.detailSections)
    }

    @Test func selfDropsAndTheIntroductionLeaveTheOrderAlone() {
        var board = DashboardBoardState()
        let moves = [
            board.moveSection(.assessment, toPositionOf: .assessment),
            board.moveSection(.introduction, toPositionOf: .situation),
            board.moveSection(.situation, toPositionOf: .introduction)
        ]
        #expect(moves == [false, false, false])
        #expect(board.order == ISBARSectionID.detailSections)
    }

    @Test func onlyLongExpandedCardsThatShrinkSpanTwoColumns() {
        func item(_ narrow: CGFloat, _ wide: CGFloat, expanded: Bool = true) -> DashboardBoardGeometry.Item {
            .init(section: .assessment, narrowHeight: narrow, wideHeight: wide, isExpanded: expanded)
        }
        #expect(item(900, 500).span(columns: 2) == 2)
        #expect(item(900, 500).span(columns: 1) == 1)
        #expect(item(900, 500, expanded: false).span(columns: 2) == 1)
        #expect(item(900, 880).span(columns: 2) == 1)
        #expect(item(400, 200).span(columns: 2) == 1)
    }

    @Test(arguments: [nil, .infinity, -.infinity, .nan, 0, -50] as [CGFloat?])
    func unusableProbesResolveToAPositiveWidth(proposed: CGFloat?) {
        for columns in 1...3 {
            let width = DashboardBoardGeometry.resolvedWidth(proposed, columns: columns, gap: 12)
            #expect(width.isFinite && width > 0)
        }
    }

    @Test(arguments: 1...3)
    func packedCardsStayInsideTheBoardWithoutOverlapping(columns: Int) {
        var board = DashboardBoardState()
        board.moveSection(.recommendation, toPositionOf: .situation)
        let heights: [CGFloat] = [180, 920, 640, 300]
        let items = zip(ISBARSectionID.detailSections, heights).map { section, height in
            DashboardBoardGeometry.Item(section: section, narrowHeight: height,
                                        wideHeight: height * 0.6, isExpanded: true)
        }
        let frames = DashboardBoardGeometry.frames(items: items, width: 901.5, columns: columns,
                                                   gap: 12, state: board)
        #expect(frames.count == 4)
        for (section, frame) in frames {
            #expect(frame.minX >= 0 && frame.minY >= 0 && frame.maxX <= 901.5 + 0.01)
            #expect(frames.allSatisfy { $0.key == section || !$0.value.intersects(frame) })
        }
    }
}
