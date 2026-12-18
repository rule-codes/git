#if JSON
    public import Git
    public import JSON

    extension Git.Path: JSON.Coded {}
#endif
