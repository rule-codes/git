#if JSON
    public import Git
    public import JSON

    extension Git.Object.ID: JSON.Coded {}
#endif
