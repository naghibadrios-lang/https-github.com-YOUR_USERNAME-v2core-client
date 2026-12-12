package main

/*
#include <stdlib.h>
*/
import "C"
import (
	"context"
	"sync"
)

var (
	mu     sync.Mutex
	cancel context.CancelFunc
)

//export StartCore
func StartCore(configPath *C.char) C.int {
	mu.Lock()
	defer mu.Unlock()
	if cancel != nil {
		cancel()
	}
	_, cancel = context.WithCancel(context.Background())
	// Initialize sing-box instance with C.GoString(configPath)
	return 0
}

//export StopCore
func StopCore() {
	mu.Lock()
	defer mu.Unlock()
	if cancel != nil {
		cancel()
		cancel = nil
	}
}

func main() {}
