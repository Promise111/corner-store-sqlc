package config

import (
	"log/slog"
	"os"

	dotenv "github.com/joho/godotenv"
)

type Config struct {
	DatabaseURL string
}

func Load() *Config {
	var err error

	err = dotenv.Load()
	if err != nil {
		slog.Error("Warning", "message", ".env file not found %v"+err.Error())
	}

	var config *Config = &Config{
		DatabaseURL: os.Getenv("DATABASE_URL"),
	}

	return config
}
