import Git
import Standard_Library_Extensions_Test_Support
import Testing

@Suite
struct `Git.Branch Tests` {
    @Test
    func `a raw value that names no branch gives none`() {
        #expect(Git.Branch(rawValue: "main")?.rawValue == "main")
        #expect(Git.Branch(rawValue: "-main") == nil)
        #expect(Git.Branch(rawValue: "a..b") == nil)
    }

    @Test
    func `branches sort by their names`() {
        #expect(["topic", "main"].compactMap(Git.Branch.init(rawValue:)).sorted() == ["main", "topic"])
    }

    #if !os(iOS) && !os(tvOS) && !os(watchOS) && !os(visionOS)
        @Test(.hang)
        func `a literal that is no branch stops the process`() async {
            await #expect(processExitsWith: .success) { _ = "a" as Git.Branch }
            await #expect(processExitsWith: .failure) { _ = "" as Git.Branch }
        }
    #endif
}
