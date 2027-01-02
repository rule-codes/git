#if JSON
    public import Git
    public import Git_Hosting
    public import JSON

    extension Git.Repository: JSON.Coded {}
#endif
