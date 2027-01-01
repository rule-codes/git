#if Pack
    import Git

    extension Git.Pack.Record {
        enum Form {
            case whole(Git.Object.Kind)
            case offset(Int)
            case name(Git.Object.ID)
        }
    }
#endif
