from fastapi import FastAPI

app = FastAPI(title="User Profile Service", version="1.0.0")

@app.get("/health")
def health_check():
    return {"status": "healthy", "service": "user-profile-service"}

@app.get("/profile")
def get_profile():
    return {"user_id": "12345", "username": "ebtsam_admin", "role": "DevOps Engineer"}

if __name__ == "__main__":
    import uvicorn
    uvicorn.run(app, host="0.0.0.0", port=8081)